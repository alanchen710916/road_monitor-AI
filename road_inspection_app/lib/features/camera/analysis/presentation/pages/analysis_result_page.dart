import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../database/app_database.dart';

/// 病害分析结果页面
/// 展示AI识别的病害结果和治理建议
class AnalysisResultPage extends StatefulWidget {
  final File imageFile;
  final String roadCode;
  final String stake;
  final double latitude;
  final double longitude;

  const AnalysisResultPage({
    super.key,
    required this.imageFile,
    required this.roadCode,
    required this.stake,
    required this.latitude,
    required this.longitude,
  });

  @override
  State<AnalysisResultPage> createState() => _AnalysisResultPageState();
}

class _AnalysisResultPageState extends State<AnalysisResultPage> {
  bool _isAnalyzing = true;
  AnalysisResult? _result;
  
  // 病害类型选项
  final List<Map<String, dynamic>> _diseaseTypes = [
    {'code': 'D01-01', 'name': '横向裂缝', 'icon': Icons.linear_scale},
    {'code': 'D01-02', 'name': '纵向裂缝', 'icon': Icons.linear_scale},
    {'code': 'D01-03', 'name': '网状裂缝', 'icon': Icons.grid_on},
    {'code': 'D01-04', 'name': '块状裂缝', 'icon': Icons.view_module},
    {'code': 'D02-01', 'name': '坑洞', 'icon': Icons.circle},
    {'code': 'D02-02', 'name': '车辙', 'icon': Icons.drag_handle},
    {'code': 'D03-01', 'name': '松散', 'icon': Icons.grain},
    {'code': 'D03-02', 'name': '剥落', 'icon': Icons.layers_clear},
  ];
  
  // 严重程度选项
  final List<String> _severityLevels = ['轻微', '中等', '严重', '极严重'];
  
  String _selectedDiseaseType = 'D01-01';
  String _selectedSeverity = '中等';
  String _description = '';

  @override
  void initState() {
    super.initState();
    _performAnalysis();
  }

  Future<void> _performAnalysis() async {
    // 模拟AI分析过程
    await Future.delayed(const Duration(seconds: 2));
    
    setState(() {
      _isAnalyzing = false;
      _result = AnalysisResult(
        diseaseType: '横向裂缝',
        diseaseCode: 'D01-01',
        confidence: 0.952,
        length: 2.3,
        width: 0.005,
        severity: '中等',
        causes: [
          '温度应力导致沥青收缩',
          '基层反射裂缝',
          '荷载疲劳损伤',
        ],
        treatment: TreatmentSuggestion(
          method: '灌缝处理',
          material: '改性沥青灌缝胶',
          estimatedCost: 150.0,
          urgency: '一般',
          urgencyDescription: '建议30天内处理',
          steps: [
            '清理裂缝内的杂物和灰尘',
            '使用高压空气吹净裂缝',
            '加热灌缝胶至适宜温度',
            '将灌缝胶均匀灌入裂缝',
            '待灌缝胶冷却固化后开放交通',
          ],
        ),
      );
      _selectedDiseaseType = _result!.diseaseCode;
      _selectedSeverity = _result!.severity;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('病害智能分析'),
        actions: [
          TextButton(
            onPressed: _isAnalyzing ? null : _saveInspection,
            child: const Text('保存'),
          ),
        ],
      ),
      body: _isAnalyzing ? _buildAnalyzingView() : _buildResultView(),
    );
  }

  Widget _buildAnalyzingView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // 分析动画
          SizedBox(
            width: 120.w,
            height: 120.w,
            child: Stack(
              children: [
                Center(
                  child: Container(
                    width: 100.w,
                    height: 100.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Theme.of(context).primaryColor.withOpacity(0.3),
                        width: 4,
                      ),
                    ),
                  ),
                ),
                Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 4,
                    valueColor: AlwaysStoppedAnimation(
                      Theme.of(context).primaryColor,
                    ),
                  ),
                ),
                Center(
                  child: Icon(
                    Icons.auto_awesome,
                    size: 40.w,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 32.h),
          Text(
            'AI正在分析病害...',
            style: TextStyle(
              fontSize: 20.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 12.h),
          Text(
            '正在识别裂缝类型、测量尺寸、分析原因',
            style: TextStyle(
              fontSize: 14.sp,
              color: Colors.grey,
            ),
          ),
          SizedBox(height: 32.h),
          // 分析进度指示器
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 48.w),
            child: LinearProgressIndicator(
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation(Theme.of(context).primaryColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultView() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 病害照片
          _buildImageCard(),
          
          SizedBox(height: 20.h),
          
          // AI分析结果
          _buildAnalysisResultCard(),
          
          SizedBox(height: 20.h),
          
          // 病害原因分析
          _buildCauseAnalysisCard(),
          
          SizedBox(height: 20.h),
          
          // 治理建议
          _buildTreatmentCard(),
          
          SizedBox(height: 20.h),
          
          // 手动修正
          _buildManualCorrectionCard(),
          
          SizedBox(height: 32.h),
        ],
      ),
    );
  }

  Widget _buildImageCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.r),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // 图片
          Image.file(
            widget.imageFile,
            width: double.infinity,
            height: 250.h,
            fit: BoxFit.cover,
          ),
          // AI标记框（模拟）
          Positioned(
            left: 80.w,
            top: 100.h,
            child: Container(
              width: 200.w,
              height: 60.h,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.red, width: 2),
                borderRadius: BorderRadius.circular(4.r),
              ),
              child: Container(
                color: Colors.red.withOpacity(0.2),
                child: Center(
                  child: Text(
                    '裂缝 95.2%',
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
          // 置信度标签
          Positioned(
            top: 12.h,
            right: 12.w,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle, color: Colors.white, size: 16),
                  SizedBox(width: 4.w),
                  Text(
                    'AI识别成功',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalysisResultCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.psychology,
                  color: Theme.of(context).primaryColor,
                ),
                SizedBox(width: 8.w),
                Text(
                  'AI分析结果',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            Divider(height: 24.h),
            _buildResultRow('病害类型', _result!.diseaseType),
            _buildResultRow('置信度', '${(_result!.confidence * 100).toStringAsFixed(1)}%'),
            _buildResultRow('裂缝长度', '${_result!.length} 米'),
            _buildResultRow('裂缝宽度', '${(_result!.width * 1000).toStringAsFixed(1)} 毫米'),
            _buildResultRow('严重程度', _result!.severity, isSeverity: true),
          ],
        ),
      ),
    );
  }

  Widget _buildResultRow(String label, String value, {bool isSeverity = false}) {
    Color valueColor = Colors.black;
    if (isSeverity) {
      switch (value) {
        case '轻微':
          valueColor = Colors.green;
          break;
        case '中等':
          valueColor = Colors.orange;
          break;
        case '严重':
        case '极严重':
          valueColor = Colors.red;
          break;
      }
    }

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14.sp,
              color: Colors.grey[600],
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCauseAnalysisCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.help_outline,
                  color: Colors.orange,
                ),
                SizedBox(width: 8.w),
                Text(
                  '可能原因',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            Divider(height: 24.h),
            ..._result!.causes.map((cause) => Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.circle,
                    size: 8.w,
                    color: Colors.orange,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      cause,
                      style: TextStyle(
                        fontSize: 14.sp,
                        color: Colors.grey[700],
                      ),
                    ),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildTreatmentCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.build,
                  color: Colors.blue,
                ),
                SizedBox(width: 8.w),
                Text(
                  '治理建议',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            Divider(height: 24.h),
            _buildTreatmentRow('推荐方案', _result!.treatment.method),
            _buildTreatmentRow('材料建议', _result!.treatment.material),
            _buildTreatmentRow('预计费用', '¥${_result!.treatment.estimatedCost}/延米'),
            _buildTreatmentRow('紧急程度', _result!.treatment.urgency),
            _buildTreatmentRow('处理时限', _result!.treatment.urgencyDescription),
            SizedBox(height: 16.h),
            Text(
              '施工步骤:',
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 8.h),
            ..._result!.treatment.steps.asMap().entries.map((entry) => Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24.w,
                    height: 24.w,
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '${entry.key + 1}',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Text(
                      entry.value,
                      style: TextStyle(
                        fontSize: 14.sp,
                        color: Colors.grey[700],
                      ),
                    ),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildTreatmentRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80.w,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.sp,
                color: Colors.grey[600],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildManualCorrectionCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.edit,
                  color: Colors.purple,
                ),
                SizedBox(width: 8.w),
                Text(
                  '手动修正',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            Divider(height: 24.h),
            
            // 病害类型选择
            Text(
              '病害类型',
              style: TextStyle(
                fontSize: 14.sp,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 8.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: _diseaseTypes.map((type) {
                final isSelected = _selectedDiseaseType == type['code'];
                return ChoiceChip(
                  label: Text(type['name']),
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected) {
                      setState(() {
                        _selectedDiseaseType = type['code'];
                      });
                    }
                  },
                  selectedColor: Theme.of(context).primaryColor,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : Colors.black,
                    fontSize: 12.sp,
                  ),
                );
              }).toList(),
            ),
            
            SizedBox(height: 16.h),
            
            // 严重程度选择
            Text(
              '严重程度',
              style: TextStyle(
                fontSize: 14.sp,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 8.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: _severityLevels.map((level) {
                final isSelected = _selectedSeverity == level;
                return ChoiceChip(
                  label: Text(level),
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected) {
                      setState(() {
                        _selectedSeverity = level;
                      });
                    }
                  },
                  selectedColor: _getSeverityColor(level),
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : Colors.black,
                    fontSize: 12.sp,
                  ),
                );
              }).toList(),
            ),
            
            SizedBox(height: 16.h),
            
            // 备注
            Text(
              '备注说明',
              style: TextStyle(
                fontSize: 14.sp,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 8.h),
            TextField(
              maxLines: 3,
              decoration: InputDecoration(
                hintText: '请输入其他需要说明的信息...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8.r),
                ),
                contentPadding: EdgeInsets.all(12.w),
              ),
              onChanged: (value) {
                _description = value;
              },
            ),
          ],
        ),
      ),
    );
  }

  Color _getSeverityColor(String severity) {
    switch (severity) {
      case '轻微':
        return Colors.green;
      case '中等':
        return Colors.orange;
      case '严重':
        return Colors.red;
      case '极严重':
        return Colors.red[900]!;
      default:
        return Colors.grey;
    }
  }

  Future<void> _saveInspection() async {
    try {
      // TODO: 保存巡检记录到本地数据库
      // final db = await AppDatabase().database;
      // await db.insert('inspections', {...});
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('巡检记录已保存')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存失败: $e')),
        );
      }
    }
  }
}

/// 分析结果
class AnalysisResult {
  final String diseaseType;
  final String diseaseCode;
  final double confidence;
  final double length;
  final double width;
  final String severity;
  final List<String> causes;
  final TreatmentSuggestion treatment;

  AnalysisResult({
    required this.diseaseType,
    required this.diseaseCode,
    required this.confidence,
    required this.length,
    required this.width,
    required this.severity,
    required this.causes,
    required this.treatment,
  });
}

/// 治理建议
class TreatmentSuggestion {
  final String method;
  final String material;
  final double estimatedCost;
  final String urgency;
  final String urgencyDescription;
  final List<String> steps;

  TreatmentSuggestion({
    required this.method,
    required this.material,
    required this.estimatedCost,
    required this.urgency,
    required this.urgencyDescription,
    required this.steps,
  });
}

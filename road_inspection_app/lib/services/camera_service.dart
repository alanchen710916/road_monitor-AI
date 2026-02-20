import 'dart:io';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:logger/logger.dart';

/// 相机服务
/// 提供拍照、水印添加等功能
class CameraService {
  final Logger _logger = Logger();
  
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  
  /// 获取相机控制器
  CameraController? get controller => _controller;
  
  /// 是否已初始化
  bool get isInitialized => _controller?.value.isInitialized ?? false;
  
  /// 初始化相机
  Future<void> initialize() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isNotEmpty) {
        await _initializeCamera(_cameras.first);
      } else {
        throw Exception('未找到可用相机');
      }
    } catch (e) {
      _logger.e('初始化相机失败: $e');
      rethrow;
    }
  }
  
  /// 初始化指定相机
  Future<void> _initializeCamera(CameraDescription camera) async {
    await _controller?.dispose();
    
    _controller = CameraController(
      camera,
      ResolutionPreset.ultraHigh,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    
    await _controller!.initialize();
    _logger.i('相机初始化成功');
  }
  
  /// 切换相机（前置/后置）
  Future<void> switchCamera() async {
    if (_cameras.length < 2) return;
    
    final currentLensDirection = _controller?.description.lensDirection;
    CameraDescription? newCamera;
    
    for (final camera in _cameras) {
      if (camera.lensDirection != currentLensDirection) {
        newCamera = camera;
        break;
      }
    }
    
    if (newCamera != null) {
      await _initializeCamera(newCamera);
    }
  }
  
  /// 拍照
  Future<File?> takePhoto() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      throw Exception('相机未初始化');
    }
    
    try {
      final XFile photo = await _controller!.takePicture();
      _logger.i('拍照成功: ${photo.path}');
      return File(photo.path);
    } catch (e) {
      _logger.e('拍照失败: $e');
      return null;
    }
  }
  
  /// 添加水印
  Future<File> addWatermark({
    required File imageFile,
    required String roadCode,
    required String stake,
    required DateTime timestamp,
    required double latitude,
    required double longitude,
    String? diseaseType,
    String? severity,
  }) async {
    try {
      // 读取原图
      final bytes = await imageFile.readAsBytes();
      img.Image? originalImage = img.decodeImage(bytes);
      
      if (originalImage == null) {
        throw Exception('无法解码图片');
      }
      
      // 创建水印文本
      final watermarkText = StringBuffer();
      watermarkText.writeln('道路: $roadCode');
      watermarkText.writeln('桩号: $stake');
      watermarkText.writeln('时间: ${_formatDateTime(timestamp)}');
      watermarkText.writeln('坐标: ${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}');
      if (diseaseType != null) {
        watermarkText.writeln('病害: $diseaseType');
      }
      if (severity != null) {
        watermarkText.writeln('程度: $severity');
      }
      
      // 添加水印背景
      final watermarkHeight = diseaseType != null ? 160 : 120;
      final newHeight = originalImage.height + watermarkHeight;
      
      img.Image watermarkedImage = img.Image(
        width: originalImage.width,
        height: newHeight,
      );
      
      // 复制原图
      img.compositeImage(
        watermarkedImage,
        originalImage,
        dstX: 0,
        dstY: 0,
      );
      
      // 添加黑色半透明背景
      img.fillRect(
        watermarkedImage,
        x1: 0,
        y1: originalImage.height,
        x2: originalImage.width,
        y2: newHeight,
        color: img.ColorRgba8(0, 0, 0, 180),
      );
      
      // 添加文字
      img.drawString(
        watermarkedImage,
        watermarkText.toString(),
        font: img.arial14,
        x: 20,
        y: originalImage.height + 20,
        color: img.ColorRgba8(255, 255, 255, 255),
      );
      
      // 保存图片
      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'IMG_${_formatDateTimeForFile(timestamp)}.jpg';
      final outputPath = path.join(directory.path, 'photos', fileName);
      
      // 确保目录存在
      await Directory(path.dirname(outputPath)).create(recursive: true);
      
      final outputFile = File(outputPath);
      await outputFile.writeAsBytes(img.encodeJpg(watermarkedImage, quality: 90));
      
      // 删除原图
      await imageFile.delete();
      
      _logger.i('水印添加成功: $outputPath');
      return outputFile;
    } catch (e) {
      _logger.e('添加水印失败: $e');
      rethrow;
    }
  }
  
  /// 压缩图片
  Future<File> compressImage(File imageFile, {int quality = 85}) async {
    try {
      final bytes = await imageFile.readAsBytes();
      img.Image? image = img.decodeImage(bytes);
      
      if (image == null) {
        throw Exception('无法解码图片');
      }
      
      // 如果图片宽度大于1920，等比例缩放
      if (image.width > 1920) {
        final ratio = 1920 / image.width;
        final newHeight = (image.height * ratio).round();
        image = img.copyResize(image, width: 1920, height: newHeight);
      }
      
      final compressedBytes = img.encodeJpg(image, quality: quality);
      await imageFile.writeAsBytes(compressedBytes);
      
      _logger.i('图片压缩成功');
      return imageFile;
    } catch (e) {
      _logger.e('图片压缩失败: $e');
      rethrow;
    }
  }
  
  /// 释放资源
  Future<void> dispose() async {
    await _controller?.dispose();
    _controller = null;
    _logger.i('相机资源已释放');
  }
  
  String _formatDateTime(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
           '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}';
  }
  
  String _formatDateTimeForFile(DateTime dt) {
    return '${dt.year}${dt.month.toString().padLeft(2, '0')}${dt.day.toString().padLeft(2, '0')}_'
           '${dt.hour.toString().padLeft(2, '0')}${dt.minute.toString().padLeft(2, '0')}${dt.second.toString().padLeft(2, '0')}';
  }
}

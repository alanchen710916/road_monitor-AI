"""
多媒体数据处理器
处理语音、视频等非结构化数据的提取和预处理
"""

import os
import tempfile
from pathlib import Path
from typing import Dict, List, Optional, Tuple, BinaryIO
import numpy as np
from datetime import datetime
import json


class AudioProcessor:
    """语音/音频处理器"""
    
    def __init__(self, whisper_model: str = 'base'):
        """
        初始化音频处理器
        
        Args:
            whisper_model: Whisper模型大小 (tiny, base, small, medium, large)
        """
        self.whisper_model = None
        self.model_size = whisper_model
        
        # 病害相关关键词库
        self.disease_keywords = {
            '裂缝': ['裂缝', '开裂', '裂纹', '裂了'],
            '坑槽': ['坑槽', '坑洞', '坑洼', '洞'],
            '车辙': ['车辙', '车痕', '压痕'],
            '拥包': ['拥包', '鼓包', '隆起'],
            '沉陷': ['沉陷', '下沉', '塌陷'],
            '积水': ['积水', '水坑', '有水'],
            '标线': ['标线', '线', '划线'],
            '杂物': ['杂物', '垃圾', '石头']
        }
    
    def load_whisper_model(self):
        """加载Whisper模型（延迟加载）"""
        if self.whisper_model is None:
            try:
                import whisper
                print(f"正在加载Whisper模型: {self.model_size}")
                self.whisper_model = whisper.load_model(self.model_size)
                print("Whisper模型加载完成")
            except ImportError:
                raise ImportError("请安装whisper: pip install openai-whisper")
        return self.whisper_model
    
    def process_audio_file(
        self,
        audio_path: str,
        extract_keywords: bool = True,
        save_transcript: bool = True
    ) -> Dict:
        """
        处理音频文件
        
        Args:
            audio_path: 音频文件路径
            extract_keywords: 是否提取关键词
            save_transcript: 是否保存转录文本
        
        Returns:
            处理结果字典
        """
        model = self.load_whisper_model()
        
        # 转录音频
        result = model.transcribe(audio_path, language='zh')
        
        transcript = result['text']
        segments = result['segments']
        
        # 构建结果
        output = {
            'audio_path': audio_path,
            'transcript': transcript,
            'language': result.get('language', 'zh'),
            'duration': segments[-1]['end'] if segments else 0,
            'segments': [
                {
                    'start': seg['start'],
                    'end': seg['end'],
                    'text': seg['text'],
                    'confidence': seg.get('avg_logprob', 0)
                }
                for seg in segments
            ]
        }
        
        # 提取病害关键词
        if extract_keywords:
            keywords = self._extract_disease_keywords(transcript)
            output['extracted_keywords'] = keywords
            output['possible_diseases'] = self._infer_diseases(keywords)
        
        # 保存转录文本
        if save_transcript:
            transcript_path = Path(audio_path).with_suffix('.txt')
            with open(transcript_path, 'w', encoding='utf-8') as f:
                f.write(transcript)
            output['transcript_path'] = str(transcript_path)
        
        return output
    
    def process_audio_stream(
        self,
        audio_data: bytes,
        sample_rate: int = 16000
    ) -> Dict:
        """
        处理音频流数据
        
        Args:
            audio_data: 音频字节数据
            sample_rate: 采样率
        
        Returns:
            处理结果
        """
        # 保存为临时文件
        with tempfile.NamedTemporaryFile(suffix='.wav', delete=False) as tmp:
            tmp.write(audio_data)
            tmp_path = tmp.name
        
        try:
            result = self.process_audio_file(tmp_path)
        finally:
            os.unlink(tmp_path)
        
        return result
    
    def _extract_disease_keywords(self, text: str) -> List[str]:
        """提取病害相关关键词"""
        keywords = []
        text_lower = text.lower()
        
        for disease, words in self.disease_keywords.items():
            for word in words:
                if word in text_lower:
                    keywords.append(word)
                    break
        
        return list(set(keywords))
    
    def _infer_diseases(self, keywords: List[str]) -> List[Dict]:
        """根据关键词推断可能的病害类型"""
        diseases = []
        
        for disease_type, words in self.disease_keywords.items():
            for keyword in keywords:
                if keyword in words:
                    diseases.append({
                        'type': disease_type,
                        'confidence': 0.7,
                        'source_keywords': [w for w in words if w in keywords]
                    })
                    break
        
        return diseases
    
    def batch_process(
        self,
        audio_dir: str,
        output_json: str = None
    ) -> List[Dict]:
        """
        批量处理音频文件
        
        Args:
            audio_dir: 音频文件目录
            output_json: 输出JSON文件路径
        
        Returns:
            处理结果列表
        """
        audio_dir = Path(audio_dir)
        audio_extensions = ['.mp3', '.wav', '.m4a', '.flac', '.aac', '.ogg']
        
        results = []
        
        for audio_file in audio_dir.iterdir():
            if audio_file.suffix.lower() in audio_extensions:
                try:
                    result = self.process_audio_file(str(audio_file))
                    results.append(result)
                    print(f"已处理: {audio_file.name}")
                except Exception as e:
                    print(f"处理失败 {audio_file.name}: {e}")
        
        # 保存结果
        if output_json:
            with open(output_json, 'w', encoding='utf-8') as f:
                json.dump(results, f, indent=2, ensure_ascii=False)
        
        return results


class VideoProcessor:
    """视频处理器"""
    
    def __init__(self, frame_interval: int = 30):
        """
        初始化视频处理器
        
        Args:
            frame_interval: 帧提取间隔（每隔多少帧提取一帧）
        """
        self.frame_interval = frame_interval
        
        # 视频质量评估阈值
        self.quality_thresholds = {
            'min_resolution': (640, 480),
            'min_brightness': 30,
            'max_blur': 100
        }
    
    def extract_frames(
        self,
        video_path: str,
        output_dir: str = None,
        max_frames: int = None
    ) -> Dict:
        """
        从视频中提取帧
        
        Args:
            video_path: 视频文件路径
            output_dir: 输出目录
            max_frames: 最大提取帧数
        
        Returns:
            提取结果
        """
        import cv2
        
        video = cv2.VideoCapture(video_path)
        
        if not video.isOpened():
            raise ValueError(f"无法打开视频: {video_path}")
        
        # 获取视频信息
        fps = video.get(cv2.CAP_PROP_FPS)
        total_frames = int(video.get(cv2.CAP_PROP_FRAME_COUNT))
        width = int(video.get(cv2.CAP_PROP_FRAME_WIDTH))
        height = int(video.get(cv2.CAP_PROP_FRAME_HEIGHT))
        duration = total_frames / fps if fps > 0 else 0
        
        # 创建输出目录
        if output_dir is None:
            output_dir = Path(video_path).parent / f"{Path(video_path).stem}_frames"
        output_dir = Path(output_dir)
        output_dir.mkdir(parents=True, exist_ok=True)
        
        extracted_frames = []
        frame_count = 0
        saved_count = 0
        
        while True:
            ret, frame = video.read()
            if not ret:
                break
            
            # 按间隔提取帧
            if frame_count % self.frame_interval == 0:
                # 质量检查
                if self._check_frame_quality(frame):
                    timestamp = frame_count / fps if fps > 0 else 0
                    frame_path = output_dir / f"frame_{saved_count:06d}_{timestamp:.2f}s.jpg"
                    cv2.imwrite(str(frame_path), frame)
                    
                    extracted_frames.append({
                        'frame_number': frame_count,
                        'timestamp': timestamp,
                        'path': str(frame_path),
                        'width': width,
                        'height': height
                    })
                    
                    saved_count += 1
                    
                    if max_frames and saved_count >= max_frames:
                        break
            
            frame_count += 1
        
        video.release()
        
        return {
            'video_path': video_path,
            'video_info': {
                'fps': fps,
                'total_frames': total_frames,
                'duration': duration,
                'width': width,
                'height': height
            },
            'extracted_frames': extracted_frames,
            'output_dir': str(output_dir),
            'total_extracted': saved_count
        }
    
    def extract_with_object_detection(
        self,
        video_path: str,
        detector,
        output_dir: str = None,
        confidence_threshold: float = 0.5
    ) -> Dict:
        """
        提取帧并进行目标检测
        
        Args:
            video_path: 视频文件路径
            detector: 目标检测器（如YOLO模型）
            output_dir: 输出目录
            confidence_threshold: 置信度阈值
        
        Returns:
            检测结果
        """
        import cv2
        
        video = cv2.VideoCapture(video_path)
        
        if not video.isOpened():
            raise ValueError(f"无法打开视频: {video_path}")
        
        fps = video.get(cv2.CAP_PROP_FPS)
        
        if output_dir is None:
            output_dir = Path(video_path).parent / f"{Path(video_path).stem}_detected"
        output_dir = Path(output_dir)
        output_dir.mkdir(parents=True, exist_ok=True)
        
        detections = []
        frame_count = 0
        
        while True:
            ret, frame = video.read()
            if not ret:
                break
            
            if frame_count % self.frame_interval == 0:
                timestamp = frame_count / fps if fps > 0 else 0
                
                # 运行检测
                results = detector(frame)
                
                # 处理检测结果
                frame_detections = self._process_detections(
                    results, timestamp, confidence_threshold
                )
                
                if frame_detections:
                    detections.extend(frame_detections)
                    
                    # 保存标注后的帧
                    annotated_frame = self._annotate_frame(frame, results)
                    frame_path = output_dir / f"detected_{frame_count:06d}.jpg"
                    cv2.imwrite(str(frame_path), annotated_frame)
            
            frame_count += 1
        
        video.release()
        
        return {
            'video_path': video_path,
            'total_frames_processed': frame_count // self.frame_interval,
            'detections': detections,
            'output_dir': str(output_dir)
        }
    
    def generate_preview(
        self,
        video_path: str,
        output_path: str,
        num_thumbnails: int = 9
    ) -> str:
        """
        生成视频预览图（缩略图网格）
        
        Args:
            video_path: 视频文件路径
            output_path: 输出预览图路径
            num_thumbnails: 缩略图数量
        
        Returns:
            输出路径
        """
        import cv2
        
        video = cv2.VideoCapture(video_path)
        total_frames = int(video.get(cv2.CAP_PROP_FRAME_COUNT))
        
        # 计算提取位置
        frame_positions = np.linspace(0, total_frames - 1, num_thumbnails, dtype=int)
        
        thumbnails = []
        for pos in frame_positions:
            video.set(cv2.CAP_PROP_POS_FRAMES, pos)
            ret, frame = video.read()
            if ret:
                thumbnails.append(frame)
        
        video.release()
        
        if not thumbnails:
            raise ValueError("无法提取缩略图")
        
        # 创建网格
        grid_size = int(np.ceil(np.sqrt(len(thumbnails))))
        thumb_h, thumb_w = thumbnails[0].shape[:2]
        thumb_w //= 2
        thumb_h //= 2
        
        # 调整大小
        thumbnails = [cv2.resize(t, (thumb_w, thumb_h)) for t in thumbnails]
        
        # 创建网格图像
        grid = np.zeros((grid_size * thumb_h, grid_size * thumb_w, 3), dtype=np.uint8)
        
        for idx, thumb in enumerate(thumbnails):
            row = idx // grid_size
            col = idx % grid_size
            grid[row * thumb_h:(row + 1) * thumb_h, col * thumb_w:(col + 1) * thumb_w] = thumb
        
        cv2.imwrite(output_path, grid)
        
        return output_path
    
    def _check_frame_quality(self, frame: np.ndarray) -> bool:
        """检查帧质量"""
        import cv2
        
        # 检查分辨率
        h, w = frame.shape[:2]
        min_w, min_h = self.quality_thresholds['min_resolution']
        if w < min_w or h < min_h:
            return False
        
        # 检查亮度
        gray = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
        brightness = np.mean(gray)
        if brightness < self.quality_thresholds['min_brightness']:
            return False
        
        # 检查模糊度（拉普拉斯方差）
        laplacian_var = cv2.Laplacian(gray, cv2.CV_64F).var()
        if laplacian_var < self.quality_thresholds['max_blur']:
            return False
        
        return True
    
    def _process_detections(
        self,
        results,
        timestamp: float,
        confidence_threshold: float
    ) -> List[Dict]:
        """处理检测结果"""
        detections = []
        
        # 假设results是YOLO格式
        if hasattr(results, 'boxes'):
            for box in results.boxes:
                if box.conf >= confidence_threshold:
                    detections.append({
                        'timestamp': timestamp,
                        'class': int(box.cls),
                        'confidence': float(box.conf),
                        'bbox': box.xyxy.tolist()
                    })
        
        return detections
    
    def _annotate_frame(self, frame: np.ndarray, results) -> np.ndarray:
        """在帧上绘制检测结果"""
        import cv2
        
        annotated = frame.copy()
        
        if hasattr(results, 'boxes'):
            for box in results.boxes:
                x1, y1, x2, y2 = map(int, box.xyxy[0])
                conf = float(box.conf)
                cls = int(box.cls)
                
                # 绘制边界框
                cv2.rectangle(annotated, (x1, y1), (x2, y2), (0, 255, 0), 2)
                
                # 绘制标签
                label = f"Class {cls}: {conf:.2f}"
                cv2.putText(
                    annotated, label, (x1, y1 - 10),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.5, (0, 255, 0), 2
                )
        
        return annotated


class MediaBatchProcessor:
    """多媒体批量处理器"""
    
    def __init__(self, output_dir: str = './processed_media'):
        self.output_dir = Path(output_dir)
        self.output_dir.mkdir(parents=True, exist_ok=True)
        
        self.audio_processor = AudioProcessor()
        self.video_processor = VideoProcessor()
    
    def process_directory(
        self,
        input_dir: str,
        process_audio: bool = True,
        process_video: bool = True
    ) -> Dict:
        """
        批量处理目录中的多媒体文件
        
        Args:
            input_dir: 输入目录
            process_audio: 是否处理音频
            process_video: 是否处理视频
        
        Returns:
            处理结果汇总
        """
        input_dir = Path(input_dir)
        
        results = {
            'audio_results': [],
            'video_results': [],
            'summary': {
                'total_files': 0,
                'processed_files': 0,
                'failed_files': 0
            }
        }
        
        # 处理音频文件
        if process_audio:
            audio_exts = ['.mp3', '.wav', '.m4a', '.flac', '.aac', '.ogg']
            audio_files = [f for f in input_dir.iterdir() 
                          if f.suffix.lower() in audio_exts]
            
            for audio_file in audio_files:
                try:
                    result = self.audio_processor.process_audio_file(str(audio_file))
                    results['audio_results'].append(result)
                    results['summary']['processed_files'] += 1
                except Exception as e:
                    results['summary']['failed_files'] += 1
                    print(f"音频处理失败 {audio_file}: {e}")
        
        # 处理视频文件
        if process_video:
            video_exts = ['.mp4', '.avi', '.mov', '.mkv', '.flv', '.wmv']
            video_files = [f for f in input_dir.iterdir() 
                          if f.suffix.lower() in video_exts]
            
            for video_file in video_files:
                try:
                    result = self.video_processor.extract_frames(str(video_file))
                    results['video_results'].append(result)
                    results['summary']['processed_files'] += 1
                except Exception as e:
                    results['summary']['failed_files'] += 1
                    print(f"视频处理失败 {video_file}: {e}")
        
        results['summary']['total_files'] = (
            len(results['audio_results']) + len(results['video_results'])
        )
        
        # 保存汇总结果
        summary_path = self.output_dir / 'processing_summary.json'
        with open(summary_path, 'w', encoding='utf-8') as f:
            json.dump(results, f, indent=2, ensure_ascii=False)
        
        return results


# 使用示例
if __name__ == '__main__':
    # 音频处理示例
    # audio_proc = AudioProcessor(whisper_model='base')
    # result = audio_proc.process_audio_file('./test_audio.mp3')
    # print(json.dumps(result, indent=2, ensure_ascii=False))
    
    # 视频处理示例
    # video_proc = VideoProcessor(frame_interval=30)
    # result = video_proc.extract_frames('./test_video.mp4', max_frames=10)
    # print(f"提取了 {result['total_extracted']} 帧")
    
    # 批量处理
    # batch_proc = MediaBatchProcessor()
    # results = batch_proc.process_directory('./media_input')
    # print(f"处理了 {results['summary']['processed_files']} 个文件")
    pass

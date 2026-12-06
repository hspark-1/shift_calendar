// ignore_for_file: non_constant_identifier_names

import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';

import '../domain/apk_update_error.dart';
import '../domain/app_update_policy.dart';

/// 인증 API Dio와 완전히 분리된, 앱 전용 파일로의 스트리밍 다운로드.
class ApkDownloadRepository {
  final Dio _dio;

  ApkDownloadRepository({HttpClientAdapter? adapter})
    : _dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 30),
          followRedirects: false,
          headers: {'Accept-Encoding': 'identity'},
        ),
      ) {
    if (adapter != null) _dio.httpClientAdapter = adapter;
  }

  Future<void> download({
    required ApkUpdateMetadata target,
    required String path,
    required CancelToken cancel_token,
    required void Function(int received) on_progress,
  }) async {
    RandomAccessFile? output;
    StreamIterator<List<int>>? chunks;
    var completed = false;
    final deadline = Timer(
      const Duration(minutes: 10),
      () => cancel_token.cancel('deadline'),
    );
    try {
      final response = await _dio.get<ResponseBody>(
        target.url.toString(),
        options: Options(
          responseType: ResponseType.stream,
          followRedirects: false,
          validateStatus: (status) => status == 200,
        ),
        cancelToken: cancel_token,
      );
      final body = response.data;
      final length = response.headers.value(Headers.contentLengthHeader);
      final encoding = response.headers.value('content-encoding');
      if (body == null ||
          (length != null && int.tryParse(length) != target.size_bytes) ||
          (encoding != null && encoding.toLowerCase() != 'identity')) {
        throw const ApkUpdateException(ApkUpdateError.integrity_failed);
      }
      // Native prepareDownload이 생성하고 반환한 앱 전용 임시 파일만 사용한다.
      output = await File(path).open(mode: FileMode.write);
      var received = 0;
      chunks = StreamIterator<List<int>>(
        body.stream.timeout(const Duration(seconds: 30)),
      );
      // 수신이 멈춘 경우에도 다음 chunk를 기다리지 않고 즉시 취소한다.
      final canceled = cancel_token.whenCancel.then<bool>(
        (error) => throw error,
      );
      while (await Future.any([chunks.moveNext(), canceled])) {
        if (cancel_token.isCancelled) throw cancel_token.cancelError!;
        final chunk = chunks.current;
        received += chunk.length;
        if (received > target.size_bytes) {
          throw const ApkUpdateException(ApkUpdateError.integrity_failed);
        }
        await output.writeFrom(chunk);
        on_progress(received);
      }
      if (cancel_token.isCancelled) throw cancel_token.cancelError!;
      if (received != target.size_bytes) {
        throw const ApkUpdateException(ApkUpdateError.integrity_failed);
      }
      await output.flush();
      completed = true;
    } on FileSystemException catch (error) {
      throw ApkUpdateException(
        error.osError?.errorCode == 28
            ? ApkUpdateError.insufficient_storage
            : ApkUpdateError.integrity_failed,
      );
    } on DioException {
      throw const ApkUpdateException(ApkUpdateError.network);
    } on TimeoutException {
      throw const ApkUpdateException(ApkUpdateError.network);
    } finally {
      deadline.cancel();
      if (!completed && !cancel_token.isCancelled) {
        cancel_token.cancel('download_failed');
      }
      await chunks?.cancel();
      await output?.close();
    }
  }

  void close() => _dio.close(force: true);
}

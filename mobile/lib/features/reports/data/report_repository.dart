import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/network/api_client.dart';
import 'models/report.dart';
import 'models/report_category.dart';
import 'models/report_pagination.dart';

class ReportRepository {
  Future<List<ReportCategory>> getCategories(int organizationId) async {
    final response = await ApiClient.dio.get(
      '/organizations/$organizationId/report-categories',
    );

    final data = Map<String, dynamic>.from(response.data as Map);

    return (data['data'] as List<dynamic>).map((item) {
      return ReportCategory.fromJson(Map<String, dynamic>.from(item as Map));
    }).toList();
  }

  Future<ReportCategory> createCategory({
    required int organizationId,
    required String name,
    String? description,
  }) async {
    final response = await ApiClient.dio.post(
      '/organizations/$organizationId/report-categories',
      data: {'name': name, 'description': description},
    );

    final data = Map<String, dynamic>.from(response.data as Map);

    return ReportCategory.fromJson(
      Map<String, dynamic>.from(data['data'] as Map),
    );
  }

  Future<ReportCategory> updateCategory({
    required int organizationId,
    required int categoryId,
    required String name,
    String? description,
  }) async {
    final response = await ApiClient.dio.patch(
      '/organizations/$organizationId/report-categories/$categoryId',
      data: {'name': name, 'description': description},
    );

    final data = Map<String, dynamic>.from(response.data as Map);

    return ReportCategory.fromJson(
      Map<String, dynamic>.from(data['data'] as Map),
    );
  }

  Future<void> updateCategoryStatus({
    required int organizationId,
    required int categoryId,
    required String status,
  }) async {
    await ApiClient.dio.patch(
      '/organizations/$organizationId/report-categories/$categoryId/status',
      data: {'status': status},
    );
  }

  Future<({List<Report> reports, ReportPagination pagination})> getReports({
    required int organizationId,
    int page = 1,
    int perPage = 15,
    String? status,
    String? priority,
  }) async {
    final response = await ApiClient.dio.get(
      '/organizations/$organizationId/reports',
      queryParameters: {
        'page': page,
        'per_page': perPage,
        'status': ?status,
        'priority': ?priority,
      },
    );

    final data = Map<String, dynamic>.from(response.data as Map);
    final reportData = data['data'] as List<dynamic>;
    final metaData = Map<String, dynamic>.from(data['meta'] as Map);

    return (
      reports: reportData.map((item) {
        return Report.fromJson(Map<String, dynamic>.from(item as Map));
      }).toList(),
      pagination: ReportPagination.fromJson(metaData),
    );
  }

  Future<Report> getReportDetail({
    required int organizationId,
    required int reportId,
  }) async {
    final response = await ApiClient.dio.get(
      '/organizations/$organizationId/reports/$reportId',
    );

    final data = Map<String, dynamic>.from(response.data as Map);

    return Report.fromJson(Map<String, dynamic>.from(data['data'] as Map));
  }

  Future<Uint8List> getAttachmentBytes({
    required int organizationId,
    required int reportId,
    required int attachmentId,
  }) async {
    final response = await ApiClient.dio.get<List<int>>(
      '/organizations/$organizationId/reports/$reportId/attachments/$attachmentId',
      options: Options(responseType: ResponseType.bytes),
    );

    final bytes = response.data;

    if (bytes == null || bytes.isEmpty) {
      throw Exception('File lampiran kosong atau gagal dimuat.');
    }

    return Uint8List.fromList(bytes);
  }

  Future<Report> createReport({
    required int organizationId,
    required int categoryId,
    int? facilityId,
    int? locationId,
    required String title,
    required String description,
    required String priority,
  }) async {
    final response = await ApiClient.dio.post(
      '/organizations/$organizationId/reports',
      data: {
        'category_id': categoryId,
        'facility_id': facilityId,
        'location_id': locationId,
        'title': title,
        'description': description,
        'priority': priority,
      },
    );

    final data = Map<String, dynamic>.from(response.data as Map);

    return Report.fromJson(Map<String, dynamic>.from(data['data'] as Map));
  }

  Future<void> uploadAttachments({
    required int organizationId,
    required int reportId,
    required List<PlatformFile> files,
    required String attachmentType,
  }) async {
    if (files.isEmpty) return;

    if (files.length > 5) {
      throw Exception('Maksimal 5 lampiran dalam satu kali upload.');
    }

    final formData = FormData();

    formData.fields.add(MapEntry('attachment_type', attachmentType));

    for (final file in files) {
      final bytes = await file.readAsBytes();

      if (bytes.isEmpty) {
        throw Exception(
          'File ${file.name} kosong atau tidak dapat dibaca. '
          'Silakan pilih ulang.',
        );
      }

      final multipartFile = MultipartFile.fromBytes(bytes, filename: file.name);

      formData.files.add(MapEntry('attachments[]', multipartFile));
    }

    await ApiClient.dio.post(
      '/organizations/$organizationId/reports/$reportId/attachments',
      data: formData,
    );
  }
}

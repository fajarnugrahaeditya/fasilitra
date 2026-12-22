import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../organization/presentation/organization_facility_provider.dart';
import '../../organization/presentation/organization_location_provider.dart';
import 'report_provider.dart';

class ReportCreatePage extends ConsumerStatefulWidget {
  final int organizationId;

  const ReportCreatePage({super.key, required this.organizationId});

  @override
  ConsumerState<ReportCreatePage> createState() => _ReportCreatePageState();
}

class _ReportCreatePageState extends ConsumerState<ReportCreatePage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  int? _categoryId;
  int? _locationId;
  int? _facilityId;
  String _priority = 'medium';

  List<PlatformFile> _files = [];
  final Map<PlatformFile, int> _fileSizes = {};

  bool _isSubmitting = false;
  int? _createdReportId;
  String? _errorMessage;

  static const int _maxFiles = 5;
  static const int _maxFileSize = 5 * 1024 * 1024;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickFiles() async {
    if (_createdReportId != null || _isSubmitting) {
      return;
    }

    try {
      final selected = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
      );

      if (!mounted || selected.isEmpty) {
        return;
      }

      if (selected.length + _files.length > _maxFiles) {
        _showMessage('Maksimal $_maxFiles file lampiran.');
        return;
      }

      final fileSizes = <PlatformFile, int>{};

      for (final file in selected) {
        final fileLength = await file.length();

        if (fileLength == null) {
          _showMessage('Ukuran file ${file.name} tidak dapat diperiksa.');
          return;
        }

        if (fileLength > _maxFileSize) {
          _showMessage(
            'Setiap file maksimal 5 MB. '
            'File terlalu besar: ${file.name}',
          );
          return;
        }

        fileSizes[file] = fileLength;
      }

      if (!mounted) return;

      setState(() {
        _files = [..._files, ...selected];
        _fileSizes.addAll(fileSizes);
        _errorMessage = null;
      });
    } catch (error) {
      _showMessage('Gagal memilih file: $error');
    }
  }

  void _removeFile(int index) {
    if (_createdReportId != null) return;

    setState(() {
      final removedFile = _files.removeAt(index);
      _fileSizes.remove(removedFile);
    });
  }

  Future<void> _submit() async {
    if (_createdReportId != null) {
      await _retryUpload();
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_categoryId == null) {
      _showMessage('Silakan pilih kategori laporan.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final report = await ref
          .read(reportRepositoryProvider)
          .createReport(
            organizationId: widget.organizationId,
            categoryId: _categoryId!,
            facilityId: _facilityId,
            locationId: _locationId,
            title: _titleController.text.trim(),
            description: _descriptionController.text.trim(),
            priority: _priority,
          );

      if (!mounted) return;

      setState(() {
        _createdReportId = report.id;
      });

      if (_files.isEmpty) {
        _finishSuccessfully();
        return;
      }

      await _uploadFiles();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            'Laporan gagal dibuat. '
            'Periksa koneksi dan coba lagi.\n$error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Future<void> _retryUpload() async {
    if (_createdReportId == null || _files.isEmpty) {
      _finishSuccessfully();
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await _uploadFiles();
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Future<void> _uploadFiles() async {
    try {
      await ref
          .read(reportRepositoryProvider)
          .uploadAttachments(
            organizationId: widget.organizationId,
            reportId: _createdReportId!,
            files: _files,
            attachmentType: 'issue',
          );

      if (!mounted) return;

      _finishSuccessfully();
    } catch (error) {
      if (!mounted) return;

      // Tampilkan pesan validasi dari server, bukan teks exception mentah.
      final data = error is DioException ? error.response?.data : null;
      final detail = data is Map ? data['message'] ?? error : error;

      setState(() {
        _errorMessage =
            'Laporan berhasil dibuat, tetapi lampiran gagal '
            'diunggah. Tekan tombol Coba Upload Lagi.\n$detail';
      });
    }
  }

  void _finishSuccessfully() {
    ref.invalidate(reportListProvider(widget.organizationId));

    _showMessage('Laporan berhasil dibuat.');

    Navigator.of(context).pop(true);
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }

    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Widget _buildCategoryField() {
    final categoriesAsync = ref.watch(
      reportCategoryListProvider(widget.organizationId),
    );

    return categoriesAsync.when(
      loading: () => const LinearProgressIndicator(),
      error: (error, stackTrace) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Gagal memuat kategori laporan.'),
          TextButton(
            onPressed: () {
              ref.invalidate(reportCategoryListProvider(widget.organizationId));
            },
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
      data: (categories) {
        final activeCategories = categories
            .where((category) => category.isActive)
            .toList();

        return DropdownButtonFormField<int>(
          initialValue: _categoryId,
          decoration: const InputDecoration(
            labelText: 'Kategori laporan *',
            border: OutlineInputBorder(),
          ),
          items: activeCategories.map((category) {
            return DropdownMenuItem<int>(
              value: category.id,
              child: Text(category.name),
            );
          }).toList(),
          onChanged: _createdReportId != null
              ? null
              : (value) {
                  setState(() {
                    _categoryId = value;
                  });
                },
          validator: (value) {
            if (value == null) {
              return 'Kategori wajib dipilih.';
            }
            return null;
          },
        );
      },
    );
  }

  Widget _buildLocationField() {
    final locationsAsync = ref.watch(
      organizationLocationListProvider(widget.organizationId),
    );

    return locationsAsync.when(
      loading: () => const LinearProgressIndicator(),
      error: (error, stackTrace) => const Text('Data lokasi gagal dimuat.'),
      data: (locations) {
        final activeLocations = locations
            .where((location) => location.isActive)
            .toList();

        return DropdownButtonFormField<int?>(
          initialValue: _locationId,
          decoration: const InputDecoration(
            labelText: 'Lokasi (opsional)',
            border: OutlineInputBorder(),
          ),
          items: [
            const DropdownMenuItem<int?>(
              value: null,
              child: Text('Tidak dipilih'),
            ),
            ...activeLocations.map(
              (location) => DropdownMenuItem<int?>(
                value: location.id,
                child: Text(location.name),
              ),
            ),
          ],
          onChanged: _createdReportId != null
              ? null
              : (value) {
                  setState(() {
                    _locationId = value;
                    _facilityId = null;
                  });
                },
        );
      },
    );
  }

  Widget _buildFacilityField() {
    final facilitiesAsync = ref.watch(
      organizationFacilityListProvider(widget.organizationId),
    );

    return facilitiesAsync.when(
      loading: () => const LinearProgressIndicator(),
      error: (error, stackTrace) => const Text('Data fasilitas gagal dimuat.'),
      data: (facilities) {
        final activeFacilities = facilities
            .where((facility) => facility.isActive)
            .where(
              (facility) =>
                  _locationId == null ||
                  facility.locationId == null ||
                  facility.locationId == _locationId,
            )
            .toList();

        return DropdownButtonFormField<int?>(
          initialValue: _facilityId,
          decoration: const InputDecoration(
            labelText: 'Fasilitas (opsional)',
            border: OutlineInputBorder(),
          ),
          items: [
            const DropdownMenuItem<int?>(
              value: null,
              child: Text('Tidak dipilih'),
            ),
            ...activeFacilities.map(
              (facility) => DropdownMenuItem<int?>(
                value: facility.id,
                child: Text('${facility.code} - ${facility.name}'),
              ),
            ),
          ],
          onChanged: _createdReportId != null
              ? null
              : (value) {
                  setState(() {
                    _facilityId = value;
                  });
                },
        );
      },
    );
  }

  Widget _buildAttachmentSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Lampiran', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(
          'Maksimal 5 file, masing-masing 5 MB. '
          'Format: JPG, JPEG, PNG, WEBP, PDF.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed:
              _isSubmitting ||
                  _createdReportId != null ||
                  _files.length >= _maxFiles
              ? null
              : _pickFiles,
          icon: const Icon(Icons.attach_file),
          label: const Text('Pilih Lampiran'),
        ),
        if (_files.isNotEmpty) ...[
          const SizedBox(height: 8),
          ...List.generate(_files.length, (index) {
            final file = _files[index];

            return Card(
              child: ListTile(
                leading: Icon(
                  file.extension?.toLowerCase() == 'pdf'
                      ? Icons.picture_as_pdf
                      : Icons.image_outlined,
                ),
                title: Text(
                  file.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(_formatFileSize(_fileSizes[file] ?? 0)),
                trailing: _createdReportId == null
                    ? IconButton(
                        onPressed: () => _removeFile(index),
                        icon: const Icon(Icons.close),
                      )
                    : const Icon(Icons.lock_outline, color: Colors.grey),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildErrorMessage() {
    if (_errorMessage == null) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        _errorMessage!,
        style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isReportCreated = _createdReportId != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Buat Laporan Kerusakan')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (isReportCreated) ...[
              const Icon(
                Icons.check_circle_outline,
                color: Colors.green,
                size: 42,
              ),
              const SizedBox(height: 8),
              Text(
                'Laporan #$_createdReportId berhasil dibuat.',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
            ],
            const Text(
              'Informasi Laporan',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
            ),
            const SizedBox(height: 16),
            _buildCategoryField(),
            const SizedBox(height: 14),
            _buildLocationField(),
            const SizedBox(height: 14),
            _buildFacilityField(),
            const SizedBox(height: 14),
            TextFormField(
              controller: _titleController,
              enabled: !isReportCreated,
              maxLength: 255,
              decoration: const InputDecoration(
                labelText: 'Judul laporan *',
                hintText: 'Contoh: Lampu koridor rusak',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Judul laporan wajib diisi.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descriptionController,
              enabled: !isReportCreated,
              minLines: 4,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Deskripsi kerusakan *',
                hintText: 'Jelaskan kondisi dan detail kerusakan...',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Deskripsi wajib diisi.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _priority,
              decoration: const InputDecoration(
                labelText: 'Prioritas',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'low', child: Text('Rendah')),
                DropdownMenuItem(value: 'medium', child: Text('Sedang')),
                DropdownMenuItem(value: 'high', child: Text('Tinggi')),
                DropdownMenuItem(value: 'critical', child: Text('Kritis')),
              ],
              onChanged: isReportCreated
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() {
                          _priority = value;
                        });
                      }
                    },
            ),
            const SizedBox(height: 24),
            _buildAttachmentSection(),
            const SizedBox(height: 20),
            _buildErrorMessage(),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _isSubmitting ? null : _submit,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      isReportCreated
                          ? Icons.cloud_upload_outlined
                          : Icons.save_outlined,
                    ),
              label: Text(
                _isSubmitting
                    ? 'Memproses...'
                    : isReportCreated
                    ? 'Coba Upload Lagi'
                    : 'Simpan Laporan',
              ),
            ),
            if (isReportCreated) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: _isSubmitting ? null : _finishSuccessfully,
                child: const Text('Kembali ke daftar laporan'),
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

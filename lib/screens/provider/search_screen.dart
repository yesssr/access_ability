// Tujuan: Menyediakan pengalaman pencarian provider yang mengikuti isi website, termasuk pencarian cepat, filter lanjutan, hasil provider yang lebih kaya informasi, debug print error yang mudah disalin saat screen bermasalah, dan navigasi detail yang menjaga back stack tanpa menggandakan judul screen.
// Caller: GoRouter /providers dan dashboard user.
// Dependensi: provider providers, provider repository, ProviderCard, AppBottomNavigation, AppSectionCard, AppTheme.
// Main Functions: _loadFilterOptions, _scheduleInitialFilter, _applyFilter, _openFilterSheet, _resetFilters, _goToPage, build.
// Side Effects: Fetch provider/service type/lokasi, debug print error master data filter, menjadwalkan filter awal setelah frame pertama, dan navigasi ke detail provider tanpa mengganti halaman pencarian maupun menggandakan judul dengan AppBar.

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/provider.dart';
import '../../providers/app_providers.dart';
import '../../providers/provider_list_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_navigation.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/provider_card.dart';

class ProviderSearchScreen extends ConsumerStatefulWidget {
  const ProviderSearchScreen({super.key});

  @override
  ConsumerState<ProviderSearchScreen> createState() =>
      _ProviderSearchScreenState();
}

class _ProviderSearchScreenState extends ConsumerState<ProviderSearchScreen> {
  final _searchController = TextEditingController();
  final _minYearsController = TextEditingController();
  final _minPriceController = TextEditingController();
  final _maxPriceController = TextEditingController();

  String? _selectedServiceTypeId;
  String? _selectedProvinceId;
  String? _selectedRegencyId;
  int _currentPage = 1;

  List<dynamic> _serviceTypes = [];
  List<dynamic> _provinces = [];
  List<dynamic> _regencies = [];

  void _debugLog(String message) {
    if (kDebugMode) {
      debugPrint('[ProviderSearchScreen] $message');
    }
  }

  @override
  void initState() {
    super.initState();
    _loadFilterOptions();
    _scheduleInitialFilter();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _minYearsController.dispose();
    _minPriceController.dispose();
    _maxPriceController.dispose();
    super.dispose();
  }

  Future<void> _loadFilterOptions() async {
    try {
      final repo = ref.read(providerRepositoryProvider);
      final serviceTypes = await repo.getServiceTypes();
      final provinces = await repo.getProvinces();
      if (!mounted) {
        return;
      }
      setState(() {
        _serviceTypes = serviceTypes;
        _provinces = provinces;
      });
    } catch (error) {
      _debugLog('_loadFilterOptions error -> $error');
    }
  }

  Future<void> _loadRegencies(String provinceId) async {
    try {
      final regencies = await ref
          .read(providerRepositoryProvider)
          .getRegencies(provinceId);
      if (!mounted) {
        return;
      }
      setState(() => _regencies = regencies);
    } catch (error) {
      _debugLog('_loadRegencies error -> provinceId=$provinceId, error=$error');
    }
  }

  void _scheduleInitialFilter() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _applyFilter();
    });
  }

  void _applyFilter() {
    _currentPage = 1;
    ref.read(providerQueryProvider.notifier).state = {
      'serviceType': _selectedServiceTypeId,
      'province': _selectedProvinceId,
      'regency': _selectedRegencyId,
      'verifiedOnly': true,
      'minYearsExperience': _minYearsController.text.trim().isEmpty
          ? null
          : int.tryParse(_minYearsController.text.trim()),
      'minPrice': _minPriceController.text.trim().isEmpty
          ? null
          : int.tryParse(_minPriceController.text.trim()),
      'maxPrice': _maxPriceController.text.trim().isEmpty
          ? null
          : int.tryParse(_maxPriceController.text.trim()),
      'page': _currentPage,
      'limit': 30,
    }..removeWhere((key, value) => value == null);
  }

  void _resetFilters() {
    setState(() {
      _selectedServiceTypeId = null;
      _selectedProvinceId = null;
      _selectedRegencyId = null;
      _regencies = [];
      _minYearsController.clear();
      _minPriceController.clear();
      _maxPriceController.clear();
    });
    _applyFilter();
  }

  void _goToPage(int page) {
    setState(() => _currentPage = page);
    final current = ref.read(providerQueryProvider);
    ref.read(providerQueryProvider.notifier).state = {...current, 'page': page};
  }

  Future<void> _openFilterSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> handleProvinceChange(String? value) async {
              setModalState(() {
                _selectedProvinceId = value;
                _selectedRegencyId = null;
                _regencies = [];
              });
              if (value == null) {
                return;
              }
              await _loadRegencies(value);
              if (mounted) {
                setModalState(() {});
              }
            }

            return Container(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        decoration: BoxDecoration(
                          color: AppTheme.border,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const AppSectionHeader(
                      title: 'Filter Lanjutan',
                      subtitle:
                          'Atur layanan, lokasi, pengalaman, dan rentang harga provider.',
                    ),
                    const SizedBox(height: 18),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedServiceTypeId,
                      decoration: const InputDecoration(
                        labelText: 'Tipe layanan',
                      ),
                      items: _serviceTypes
                          .map(
                            (item) => DropdownMenuItem<String>(
                              value: item.id.toString(),
                              child: Text(item.name),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setModalState(() => _selectedServiceTypeId = value),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedProvinceId,
                      decoration: const InputDecoration(labelText: 'Provinsi'),
                      items: _provinces
                          .map(
                            (item) => DropdownMenuItem<String>(
                              value: item.id.toString(),
                              child: Text(item.name),
                            ),
                          )
                          .toList(),
                      onChanged: handleProvinceChange,
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedRegencyId,
                      decoration: const InputDecoration(
                        labelText: 'Kabupaten/Kota',
                      ),
                      items: _regencies
                          .map(
                            (item) => DropdownMenuItem<String>(
                              value: item.id.toString(),
                              child: Text(item.name),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setModalState(() => _selectedRegencyId = value),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _minYearsController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Minimal tahun pengalaman',
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _minPriceController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Harga minimum',
                              prefixText: 'Rp ',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _maxPriceController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Harga maksimum',
                              prefixText: 'Rp ',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              _resetFilters();
                              Navigator.of(context).pop();
                            },
                            child: const Text('Reset'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: () {
                              _applyFilter();
                              Navigator.of(context).pop();
                            },
                            child: const Text('Terapkan'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  List<ProviderProfile> _filterProvidersBySearch(List<ProviderProfile> items) {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) {
      return items;
    }

    return items.where((provider) {
      final fullName = provider.fullName.toLowerCase();
      final location = [
        provider.baseLocationCity,
        provider.regencyName,
        provider.provinceName,
      ].whereType<String>().join(' ').toLowerCase();
      final specialization = provider.specializations
          .map((item) => item.name.toLowerCase())
          .join(' ');

      return fullName.contains(query) ||
          location.contains(query) ||
          specialization.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final providersAsync = ref.watch(providerListProvider);

    return AppPage(
      appBar: AppBar(title: const Text('Cari Provider')),
      bottomNavigationBar: const AppBottomNavigation(
        role: AppNavRole.user,
        currentIndex: 1,
      ),
      child: RefreshIndicator(
        onRefresh: () async => ref.refresh(providerListProvider.future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Cari nama, lokasi, atau layanan',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: _openFilterSheet,
                  icon: const Icon(Icons.tune_rounded),
                  label: const Text('Filter'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (_selectedServiceTypeId != null)
                  _ActiveFilterChip(
                    label: 'Layanan dipilih',
                    onDeleted: () {
                      setState(() => _selectedServiceTypeId = null);
                      _applyFilter();
                    },
                  ),
                if (_selectedProvinceId != null)
                  _ActiveFilterChip(
                    label: 'Provinsi dipilih',
                    onDeleted: () {
                      setState(() {
                        _selectedProvinceId = null;
                        _selectedRegencyId = null;
                        _regencies = [];
                      });
                      _applyFilter();
                    },
                  ),
                if (_minYearsController.text.isNotEmpty)
                  _ActiveFilterChip(
                    label: 'Min ${_minYearsController.text} tahun',
                    onDeleted: () {
                      setState(() => _minYearsController.clear());
                      _applyFilter();
                    },
                  ),
                if (_minPriceController.text.isNotEmpty ||
                    _maxPriceController.text.isNotEmpty)
                  _ActiveFilterChip(
                    label: 'Harga disaring',
                    onDeleted: () {
                      setState(() {
                        _minPriceController.clear();
                        _maxPriceController.clear();
                      });
                      _applyFilter();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 20),
            providersAsync.when(
              data: (paginatedList) {
                final filteredItems = _filterProvidersBySearch(
                  paginatedList.items,
                );

                if (filteredItems.isEmpty) {
                  return const AppMessageState(
                    title: 'Belum ada provider yang cocok',
                    message:
                        'Coba ubah kata kunci atau filter untuk menemukan provider lain.',
                    icon: Icons.person_search_rounded,
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSectionHeader(
                      title: 'Hasil pencarian',
                      subtitle:
                          '${filteredItems.length} provider tampil sesuai pencarian Anda.',
                    ),
                    const SizedBox(height: 14),
                    for (final item in filteredItems)
                      ProviderCard(
                        provider: item,
                        onTap: () => context.push(
                          '/providers/${item.id}',
                          extra: item,
                        ),
                      ),
                    AppSectionCard(
                      child: Column(
                        children: [
                          Text(
                            'Halaman ${paginatedList.pagination.page} dari ${paginatedList.pagination.totalPages}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed:
                                      paginatedList.pagination.hasPreviousPage
                                      ? () => _goToPage(
                                          paginatedList.pagination.page - 1,
                                        )
                                      : null,
                                  child: const Text('Sebelumnya'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: FilledButton.tonal(
                                  onPressed:
                                      paginatedList.pagination.hasNextPage
                                      ? () => _goToPage(
                                          paginatedList.pagination.page + 1,
                                        )
                                      : null,
                                  child: const Text('Selanjutnya'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
              error: (error, _) =>
                  AppMessageState(title: 'Terjadi kendala', message: '$error'),
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: CenterLoading(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveFilterChip extends StatelessWidget {
  const _ActiveFilterChip({required this.label, required this.onDeleted});

  final String label;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label),
      onDeleted: onDeleted,
      deleteIcon: const Icon(Icons.close_rounded, size: 16),
    );
  }
}

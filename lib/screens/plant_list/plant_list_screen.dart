import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/plant_provider.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_success_dialog.dart';
import 'add_plant_screen.dart';
import 'widgets/plant_card_item.dart';
import 'widgets/plant_empty_state.dart';
import 'widgets/plant_filter_modal.dart';

class PlantListScreen extends StatefulWidget {
  const PlantListScreen({super.key});

  @override
  State<PlantListScreen> createState() => _PlantListScreenState();
}

class _PlantListScreenState extends State<PlantListScreen> {
  final TextEditingController _searchController = TextEditingController();

  final List<String> _filterChips = [
    'Semua',
    'Sehat',
    'Perlu Rawat',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    Provider.of<PlantProvider>(context, listen: false).setSearchQuery('');
  }

  Future<void> _navigateToAddPlantScreen() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => const AddPlantScreen(),
      ),
    );

    if (result == true && mounted) {
      final plantProvider = Provider.of<PlantProvider>(context, listen: false);
      final latestPlant =
          plantProvider.plants.isNotEmpty ? plantProvider.plants.first : null;
      final plantName = latestPlant?.name ?? 'Tanaman Baru';

      AppSuccessDialog.show(
        context: context,
        title: 'Data Tanaman Ditambahkan!',
        message:
            'Data "$plantName" berhasil disimpan dan ditambahkan ke daftar pemantauan.',
        buttonText: 'Lihat Daftar Tanaman',
        autoDismissDuration: null,
        onContinue: () {},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final plantProvider = Provider.of<PlantProvider>(context);
    final topInset = MediaQuery.of(context).padding.top;
    final filteredList = plantProvider.filteredPlants;
    final isListEmpty = filteredList.isEmpty;
    final isSearchOrFilterActive =
        plantProvider.searchQuery.trim().isNotEmpty ||
        plantProvider.selectedFilter != 'Semua';
    final isNotFoundState =
        isListEmpty && (plantProvider.plants.isNotEmpty || isSearchOrFilterActive);

    return Scaffold(
      backgroundColor: AppColors.plantListBackground,
      body: Stack(
        children: [
          Column(
            children: [
              _buildHeader(topInset),

              _buildFilterChipsRow(plantProvider),

              Expanded(
                child: isListEmpty
                    ? (isNotFoundState
                        ? _buildPlantNotFoundState(plantProvider)
                        : PlantEmptyState(
                            onAddPlant: _navigateToAddPlantScreen,
                          ))
                    : ListView.separated(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.only(
                          top: 8,
                          bottom: 100,
                        ),
                        itemCount: filteredList.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          return PlantCardItem(plant: filteredList[index]);
                        },
                      ),
              ),
            ],
          ),

          if (!isListEmpty)
            Positioned(
              right: 20,
              bottom: 24,
              child: _buildFloatingAddButton(),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader(double topInset) {
    final headerContentHeight = topInset + 92;
    final totalHeaderHeight = headerContentHeight + 24;

    return SizedBox(
      height: totalHeaderHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: headerContentHeight,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF599151),
                    Color(0xFF2C961B),
                    Color(0xFF6FBD5F),
                  ],
                  stops: [0.0, 0.55, 1.0],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x24002600),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 20, right: 20, top: 16),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            if (Navigator.of(context).canPop()) {
                              Navigator.of(context).pop();
                            } else {
                              Provider.of<NavigationProvider>(
                                context,
                                listen: false,
                              ).goBackTab();
                            }
                          },
                          child: Container(
                            width: 36,
                            height: 36,
                            color: Colors.transparent,
                            alignment: Alignment.centerLeft,
                            child: const Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),

                        const Expanded(
                          child: Text(
                            'Daftar Tanaman',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),

                        GestureDetector(
                          onTap: () => PlantFilterModal.show(context),
                          child: Container(
                            width: 36,
                            height: 36,
                            alignment: Alignment.centerRight,
                            color: Colors.transparent,
                            child: const Icon(
                              Icons.filter_alt_outlined,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          Positioned(
            bottom: 0,
            left: 24,
            right: 24,
            height: 48,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F002600),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: Color(0xFF8E8E8E),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      textAlignVertical: TextAlignVertical.center,
                      onChanged: (val) {
                        Provider.of<PlantProvider>(context, listen: false)
                            .setSearchQuery(val);
                      },
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        color: Color(0xFF111827),
                      ),
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                        hintText: 'Cari nama tanaman atau blok…',
                        hintStyle: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF8E8E8E),
                        ),
                      ),
                    ),
                  ),
                  if (_searchController.text.isNotEmpty)
                    GestureDetector(
                      onTap: _clearSearch,
                      child: const Padding(
                        padding: EdgeInsets.only(left: 8),
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: Color(0xFF8E8E8E),
                        ),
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

  Widget _buildFilterChipsRow(PlantProvider plantProvider) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: _filterChips.map((chipName) {
            final isSelected =
                plantProvider.selectedFilter.toLowerCase() == chipName.toLowerCase();

            String chipLabel;
            if (chipName.toLowerCase() == 'semua') {
              chipLabel = 'Semua (${plantProvider.plants.length})';
            } else {
              chipLabel = chipName;
            }

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () {
                  plantProvider.setSelectedFilter(chipName);
                },
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? AppColors.plantListChipActiveGradient
                        : null,
                    color: isSelected ? null : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: isSelected
                        ? null
                        : Border.all(
                            color: const Color(0xFFE5E7EB),
                            width: 1,
                          ),
                    boxShadow: isSelected
                        ? const [
                            BoxShadow(
                              color: Color(0x33178401),
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    chipLabel,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? Colors.white : const Color(0xFF4B5563),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildFloatingAddButton() {
    return Container(
      width: 52,
      height: 52,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            Color(0xFF389D33),
            Color(0xFF178401),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x4D178401),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: _navigateToAddPlantScreen,
          child: const Center(
            child: Icon(
              Icons.add_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlantNotFoundState(PlantProvider plantProvider) {
    final query = plantProvider.searchQuery.trim();
    final message = query.isNotEmpty
        ? 'Tidak ada tanaman yang cocok dengan kata kunci "$query".\nCoba periksa ejaan atau ubah filter pencarian Anda.'
        : 'Tidak ada tanaman pada kategori "${plantProvider.selectedFilter}".';

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color(0x12002600),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFFF3FAF2),
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFD8F0D6),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Icon(
                      Icons.find_in_page_outlined,
                      size: 38,
                      color: Color(0xFF178401),
                    ),
                    Positioned(
                      top: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEAEA),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          '?',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFCC0000),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Tanaman Tidak Ditemukan',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w400,
                fontSize: 12,
                height: 1.45,
                color: Color(0xFF6B7280),
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () {
                _searchController.clear();
                plantProvider.setSearchQuery('');
                if (plantProvider.selectedFilter != 'Semua') {
                  plantProvider.setSelectedFilter('Semua');
                }
              },
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 12,
                ),
                side: const BorderSide(
                  color: Color(0xFF178401),
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: const Text(
                'Reset Pencarian',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: Color(0xFF178401),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

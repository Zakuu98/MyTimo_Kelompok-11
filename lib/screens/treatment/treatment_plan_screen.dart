import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/treatment_model.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/treatment_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/mytimo_bottom_nav.dart';
import 'add_treatment_screen.dart';
import 'treatment_progress_screen.dart';

class TreatmentPlanScreen extends StatefulWidget {
  const TreatmentPlanScreen({super.key});

  @override
  State<TreatmentPlanScreen> createState() => _TreatmentPlanScreenState();
}

class _TreatmentPlanScreenState extends State<TreatmentPlanScreen> {
  int _selectedTab = 0;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _buildHeaderWithSearchBar(topInset),
          _buildTabFilter(),
          Expanded(child: _buildPlanList()),
        ],
      ),
      floatingActionButton: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF389D33), Color(0xFF178401)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          shape: BoxShape.circle,
          boxShadow: const [
            BoxShadow(
              color: Color(0x3D002600),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: context.read<TreatmentProvider>(),
                    child: const AddTreatmentScreen(),
                  ),
                ),
              );
            },
            child: const Icon(
              Icons.add_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
        ),
      ),
      bottomNavigationBar: const MyTimoBottomNav(activeIndex: 1),
    );
  }

  Widget _buildHeaderWithSearchBar(double topInset) {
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
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x24002600),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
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
                              try {
                                Provider.of<NavigationProvider>(
                                  context,
                                  listen: false,
                                ).goBackTab();
                              } catch (_) {}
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
                            'Rencana Penanganan',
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
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  const Icon(
                    Icons.search_rounded,
                    color: Color(0xFF8E8E8E),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (val) => setState(() => _searchQuery = val),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        color: Color(0xFF111827),
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        hintText: 'Cari rencana atau tanaman...',
                        hintStyle: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          color: Color(0xFF8E8E8E),
                        ),
                        border: InputBorder.none,
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(
                                  Icons.clear_rounded,
                                  size: 18,
                                  color: Color(0xFF8E8E8E),
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabFilter() {
    return Consumer<TreatmentProvider>(
      builder: (context, provider, _) {
        final semua = provider.plans.length;
        final berjalan = provider.activePlans.length;
        final selesai = provider.completedPlans.length;
        final tabs = [
          ('Semua', semua),
          ('Berjalan', berjalan),
          ('Selesai', selesai),
        ];
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: tabs.asMap().entries.map((entry) {
                final isSelected = _selectedTab == entry.key;
                final label = entry.value.$1;
                final count = entry.value.$2;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedTab = entry.key),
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
                        '$label ($count)',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF4B5563),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlanList() {
    return Consumer<TreatmentProvider>(
      builder: (context, provider, _) {
        List<TreatmentPlan> plans;
        switch (_selectedTab) {
          case 1:
            plans = provider.activePlans;
            break;
          case 2:
            plans = provider.completedPlans;
            break;
          default:
            plans = provider.plans.toList();
        }

        if (_searchQuery.isNotEmpty) {
          plans = plans
              .where((p) =>
                  p.plantName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                  p.diseaseName.toLowerCase().contains(_searchQuery.toLowerCase()))
              .toList();
        }

        if (plans.isEmpty) {
          return _buildEmptyState();
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
          itemCount: plans.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) =>
              _buildPlanCard(context, plans[index], provider),
        );
      },
    );
  }

  Widget _buildPlanCard(
      BuildContext context, TreatmentPlan plan, TreatmentProvider provider) {
    final statusColor = _getStatusColor(plan.status);
    final priorityColor = _getPriorityColor(plan.priority);

    return AppCard(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value: provider,
              child: TreatmentProgressScreen(planId: plan.id),
            ),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(plan.plantName, style: AppTextStyles.bodyMedium),
                    const SizedBox(height: AppSizes.p2),
                    Text(plan.diseaseName, style: AppTextStyles.bodyMuted),
                  ],
                ),
              ),
              _buildStatusBadge(plan.status.label, statusColor),
            ],
          ),
          const SizedBox(height: AppSizes.p12),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: AppSizes.roundedFull,
                  child: LinearProgressIndicator(
                    value: plan.progressPercent,
                    backgroundColor: AppColors.border,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      plan.status == TreatmentStatus.selesai
                          ? AppColors.primaryGreen
                          : AppColors.primaryGreenLight,
                    ),
                    minHeight: 6,
                  ),
                ),
              ),
              const SizedBox(width: AppSizes.p10),
              Text(
                '${plan.completedSteps}/${plan.totalSteps}',
                style: AppTextStyles.metricLabel,
              ),
            ],
          ),
          const SizedBox(height: AppSizes.p10),
          Row(
            children: [
              const Icon(Icons.calendar_today_rounded,
                  size: 13, color: AppColors.textMuted),
              const SizedBox(width: AppSizes.p4),
              Text(
                'Target: ${_formatDate(plan.targetDate)}',
                style: AppTextStyles.metricLabel,
              ),
              const Spacer(),
              _buildStatusBadge(plan.priority.label, priorityColor),
            ],
          ),
          if (plan.isOverdue) ...[
            const SizedBox(height: AppSizes.p8),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.p10, vertical: AppSizes.p4),
              decoration: BoxDecoration(
                color: AppColors.tomatoRedLight,
                borderRadius: AppSizes.roundedFull,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.alarm_rounded,
                      size: 12, color: AppColors.tomatoRed),
                  const SizedBox(width: AppSizes.p4),
                  Text(
                    'Terlambat!',
                    style: AppTextStyles.badgeText
                        .copyWith(color: AppColors.tomatoRed),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.p10, vertical: AppSizes.p4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppSizes.roundedFull,
      ),
      child: Text(
        label,
        style: AppTextStyles.badgeText.copyWith(color: color),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.p32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSizes.p24),
              decoration: const BoxDecoration(
                color: AppColors.primaryGreenSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.assignment_outlined,
                  size: 56, color: AppColors.primaryGreen),
            ),
            const SizedBox(height: AppSizes.p20),
            const Text('Belum Ada Rencana',
                style: AppTextStyles.heading3),
            const SizedBox(height: AppSizes.p8),
            const Text(
              'Tambahkan rencana penanganan baru berdasarkan hasil diagnosis penyakit tanaman.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMuted,
            ),
            const SizedBox(height: AppSizes.p24),
            AppButton(
              label: '+ Buat Rencana Baru',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChangeNotifierProvider.value(
                      value: context.read<TreatmentProvider>(),
                      child: const AddTreatmentScreen(),
                    ),
                  ),
                );
              },
              width: 200,
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(TreatmentStatus status) {
    switch (status) {
      case TreatmentStatus.sedangBerjalan:
        return AppColors.primaryGreen;
      case TreatmentStatus.selesai:
        return const Color(0xFF1565C0);
      case TreatmentStatus.dibatalkan:
        return AppColors.textMuted;
      case TreatmentStatus.belumDimulai:
        return AppColors.warningOrange;
    }
  }

  Color _getPriorityColor(TreatmentPriority priority) {
    switch (priority) {
      case TreatmentPriority.rendah:
        return AppColors.textSecondary;
      case TreatmentPriority.sedang:
        return AppColors.warningOrange;
      case TreatmentPriority.tinggi:
        return const Color(0xFFE65100);
      case TreatmentPriority.mendesak:
        return AppColors.tomatoRed;
    }
  }

  String _formatDate(DateTime date) {
    final months = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agt', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    return '${date.day} ${months[date.month]} ${date.year}';
  }
}


import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:depi_final_project/l10n/generated/app_localizations.dart';
import 'package:depi_final_project/core/widgets/feedback/app_feedback.dart';
import 'package:depi_final_project/features/customer/cart/logic/cubits/customer_cart_cubit.dart';
import 'package:depi_final_project/features/customer/cart/logic/cubits/customer_cart_state.dart';
import 'package:depi_final_project/features/customer/cart/presentation/screens/customer_cart_screen.dart';
import 'package:depi_final_project/features/customer/orders/logic/cubits/customer_orders_cubit.dart';
import 'package:depi_final_project/features/customer/orders/presentation/screens/customer_orders_screen.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/pharmacy_details_repository.dart';
import 'package:depi_final_project/features/customer/shared/services/medicine_api_service.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/presentation/screens/pharmacy_details_screen.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/presentation/widgets/cart_bottom_sheet_widget.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/presentation/widgets/floating_cart_bar.dart';
import 'package:depi_final_project/features/customer/shared/customer_auth_helper.dart';
import 'package:depi_final_project/features/customer/shared/widgets/customer_bottom_nav_bar.dart';

import '../../data/models/pharmacy_search_result_model.dart';
import '../../data/repositories/firebase_pharmacy_search_repository.dart';
import '../../data/repositories/pharmacy_search_repository.dart';
import '../../logic/cubits/pharmacy_search_cubit.dart';
import '../../logic/cubits/pharmacy_search_state.dart';
import '../widgets/empty_search_state_widget.dart';
import '../widgets/filter_bottom_sheet.dart';
import '../widgets/global_medicine_search_bar.dart';
import '../widgets/pharmacy_search_result_card.dart';
import '../widgets/search_header_widget.dart';
import '../widgets/sort_options_bar.dart';

class PharmacySearchScreen extends StatelessWidget {
  final PharmacySearchRepository? repository;
  final PharmacyDetailsRepository? pharmacyDetailsRepository;
  final MedicineApiService? medicineApiService;
  final String? initialQuery;
  final ValueChanged<PharmacySearchResultModel>? onPharmacySelected;
  final bool showBottomNavBar;

  const PharmacySearchScreen({
    super.key,
    this.repository,
    this.pharmacyDetailsRepository,
    this.medicineApiService,
    this.initialQuery,
    this.onPharmacySelected,
    this.showBottomNavBar = true,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final repo = repository ?? FirebasePharmacySearchRepository();
        final cubit = PharmacySearchCubit(
          repository: repo,
          medicineApiService: medicineApiService,
        );
        if (initialQuery != null && initialQuery!.isNotEmpty) {
          cubit.updateSearchQuery(initialQuery!);
        }
        return cubit;
      },
      child: _PharmacySearchView(
        pharmacyDetailsRepository: pharmacyDetailsRepository,
        medicineApiService: medicineApiService,
        onPharmacySelected: onPharmacySelected,
        showBottomNavBar: showBottomNavBar,
      ),
    );
  }
}

class _PharmacySearchView extends StatefulWidget {
  final PharmacyDetailsRepository? pharmacyDetailsRepository;
  final MedicineApiService? medicineApiService;
  final ValueChanged<PharmacySearchResultModel>? onPharmacySelected;

  final bool showBottomNavBar;

  const _PharmacySearchView({
    required this.showBottomNavBar,
    this.pharmacyDetailsRepository,
    this.medicineApiService,
    this.onPharmacySelected,
  });

  @override
  State<_PharmacySearchView> createState() => _PharmacySearchViewState();
}

class _PharmacySearchViewState extends State<_PharmacySearchView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authCubit = CustomerAuthHelper.maybeRead(context);
      if (authCubit != null &&
          authCubit.isAuthenticated &&
          authCubit.currentUser == null) {
        authCubit.refreshCurrentUserProfile();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final authCubit = CustomerAuthHelper.maybeWatch(context);

    CustomerCartCubit? cartCubit;
    try {
      cartCubit = context.watch<CustomerCartCubit>();
    } catch (_) {
      cartCubit = null;
    }

    CustomerOrdersCubit? ordersCubit;
    try {
      ordersCubit = context.watch<CustomerOrdersCubit>();
    } catch (_) {
      ordersCubit = null;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFAFCFC),
      bottomNavigationBar: widget.showBottomNavBar
          ? const CustomerBottomNavBar(currentIndex: 1)
          : null,
      body: SafeArea(
        child: BlocConsumer<PharmacySearchCubit, PharmacySearchState>(
          listener: (context, state) {
            if (state.status == PharmacySearchStatus.error &&
                state.errorMessage != null) {
              AppFeedback.showSnackBar(
                context,
                state.errorMessage!,
                type: FeedbackType.error,
              );
            }
          },
          builder: (context, state) {
            return Column(
              children: [
                // Top Header (Title, live coverage, location, Account, Cart & Orders shortcuts)
                SearchHeaderWidget(
                  onBack: () => Navigator.of(context).maybePop(),
                  locationLabel: state.userLatitude == null
                      ? AppLocalizations.of(context)!.locationNotSet
                      : AppLocalizations.of(context)!.locationSummary(
                          AppLocalizations.of(context)!.within15Km,
                        ),
                  onChangeLocation: () => _requestCurrentLocation(context),
                  isAuthenticated: authCubit?.isAuthenticated ?? false,
                  userName: authCubit?.currentUserName,
                  userEmail: authCubit?.currentEmail,
                  onSignOut: authCubit != null
                      ? () => CustomerAuthHelper.confirmAndSignOut(context)
                      : null,
                  onSignIn: authCubit != null
                      ? () => CustomerAuthHelper.navigateToLogin(context)
                      : null,
                  cartItemCount: cartCubit?.state.totalItemCount ?? 0,
                  onOpenCart: cartCubit != null
                      ? () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CustomerCartScreen(),
                          ),
                        )
                      : null,
                  activeOrdersCount: ordersCubit?.state.activeOrdersCount ?? 0,
                  onOpenOrders: ordersCubit != null
                      ? () {
                          if (!CustomerAuthHelper.ensureAuthenticated(
                            context,
                            message: 'يرجى تسجيل الدخول لعرض طلباتك',
                          )) {
                            return;
                          }
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const CustomerOrdersScreen(),
                            ),
                          );
                        }
                      : null,
                ),

                // Global Medicine Search Bar + Filter Icon with Badge
                GlobalMedicineSearchBar(
                  initialQuery: state.searchQuery,
                  activeFilterCount: state.filters.activeCount,
                  onSearchChanged: (query) {
                    context.read<PharmacySearchCubit>().updateSearchQuery(
                      query,
                    );
                  },
                  onClear: () {
                    context.read<PharmacySearchCubit>().clearSearch();
                  },
                  onOpenFilters: () {
                    FilterBottomSheet.show(
                      context,
                      currentFilters: state.filters,
                      categories: state.categories,
                      onApply: (newFilters) {
                        context.read<PharmacySearchCubit>().updateFilters(
                          newFilters,
                        );
                      },
                    );
                  },
                ),

                // Sorting Options Bar (Nearest, Highest Rating, Fastest Delivery, Lowest Price)
                SortOptionsBar(
                  selectedSort: state.sortOption,
                  onSortSelected: (option) {
                    context.read<PharmacySearchCubit>().updateSortOption(
                      option,
                    );
                  },
                ),

                // Fast Category Chips Row
                _buildFastCategories(context, state),

                // Results Count & Subtitle Bar
                _buildResultsSummaryBar(context, state),

                // Pharmacies List
                Expanded(
                  child: state.userLatitude == null
                      ? _LocationRequiredView(
                          isLoading: state.isRequestingLocation,
                          errorCode: state.locationErrorCode,
                          errorMessage: state.errorMessage,
                          onRetry: () =>
                              unawaited(_requestCurrentLocation(context)),
                          onOpenSettings: () => _openLocationSettings(
                            context,
                            state.locationErrorCode,
                          ),
                        )
                      : state.status == PharmacySearchStatus.loading
                      ? const Center(child: CircularProgressIndicator())
                      : state.status == PharmacySearchStatus.error
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              state.errorMessage ??
                                  AppLocalizations.of(context)!
                                      .pharmacyLoadFailed,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : state.results.isEmpty &&
                            state.searchQuery.isEmpty &&
                            state.filters.activeCount == 0
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              AppLocalizations.of(context)!.noNearbyPharmacies,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : state.results.isEmpty
                      ? EmptySearchStateWidget(
                          query: state.searchQuery,
                          onReset: () {
                            context.read<PharmacySearchCubit>().clearSearch();
                            context.read<PharmacySearchCubit>().resetFilters();
                          },
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 24, top: 4),
                          itemCount: state.results.length,
                          itemBuilder: (context, index) {
                            final result = state.results[index];
                            return PharmacySearchResultCard(
                              result: result,
                              onTap: () => _navigateToPharmacyDetails(
                                context,
                                result,
                                state.searchQuery,
                              ),
                            );
                          },
                        ),
                ),

                // Persistent Floating Cart Bar across pharmacies
                if (cartCubit != null && cartCubit.state.isNotEmpty)
                  FloatingCartBar(
                    totalAmount: cartCubit.state.grandTotal,
                    itemCount: cartCubit.state.totalItemCount,
                    onViewCart: () => _showCartSheet(context, cartCubit!),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _requestCurrentLocation(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await context.read<PharmacySearchCubit>().requestCurrentLocation();
      if (context.mounted) {
        AppFeedback.showSnackBar(
          context,
          l10n.locationUpdated,
          type: FeedbackType.information,
        );
      }
    } on LocationAccessException catch (error) {
      if (!context.mounted) return;
      final message = switch (error.code) {
        'disabled' => l10n.locationServicesDisabled,
        'denied' => l10n.locationPermissionDenied,
        'permanentlyDenied' => l10n.locationPermissionPermanentlyDenied,
        _ => l10n.locationRequestFailed(error.cause?.toString() ?? error.code),
      };
      AppFeedback.showSnackBar(context, message, type: FeedbackType.error);
    } on Exception catch (error) {
      if (!context.mounted) return;
      AppFeedback.showSnackBar(
        context,
        l10n.locationRequestFailed(error.toString()),
        type: FeedbackType.error,
      );
    }
  }

  Future<void> _openLocationSettings(
    BuildContext context,
    String? errorCode,
  ) async {
    try {
      final opened = errorCode == 'disabled'
          ? await Geolocator.openLocationSettings()
          : await Geolocator.openAppSettings();
      if (!opened && context.mounted) {
        AppFeedback.showSnackBar(
          context,
          AppLocalizations.of(context)!.openSettingsFailed,
          type: FeedbackType.error,
        );
      }
    } on Exception catch (error) {
      if (!context.mounted) return;
      AppFeedback.showSnackBar(
        context,
        '${AppLocalizations.of(context)!.openSettingsFailed}: $error',
        type: FeedbackType.error,
      );
    }
  }

  Widget _buildFastCategories(BuildContext context, PharmacySearchState state) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      height: 36,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: state.categories.map((cat) {
            final isSelected = state.filters.selectedCategory == cat;

            return Padding(
              padding: const EdgeInsets.only(left: 6.0),
              child: ChoiceChip(
                label: Text(_localizedCategory(cat, l10n)),
                selected: isSelected,
                onSelected: (selected) {
                  context.read<PharmacySearchCubit>().selectCategory(
                    selected ? cat : 'الكل',
                  );
                },
                selectedColor: const Color(0xFF005C53),
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : const Color(0xFF475569),
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
                backgroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: isSelected
                        ? const Color(0xFF005C53)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildResultsSummaryBar(
    BuildContext context,
    PharmacySearchState state,
  ) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            l10n.availablePharmaciesCount(state.results.length),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
          if (state.searchQuery.isNotEmpty)
            Flexible(
              child: Text(
                l10n.medicineSearchResults(state.searchQuery),
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF005C53),
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }

  String _localizedCategory(String category, AppLocalizations l10n) {
    switch (category) {
      case 'الكل':
        return l10n.all;
      case 'مسكنات وحرارة':
        return l10n.analgesicsCategory;
      case 'البرد والإنفلونزا':
        return l10n.coldFluCategory;
      case 'فيتامينات ومناعة':
        return l10n.vitaminsCategory;
      case 'أدوية الجهاز الهضمي':
        return l10n.digestiveCategory;
      case 'مضادات حيوية':
        return l10n.antibioticsCategory;
      case 'العناية والجلدية':
        return l10n.dermatologyCategory;
      case 'أدوية الضغط والقلب':
        return l10n.heartCategory;
      default:
        return category;
    }
  }

  void _navigateToPharmacyDetails(
    BuildContext context,
    PharmacySearchResultModel result,
    String currentSearchQuery,
  ) {
    if (widget.onPharmacySelected != null) {
      widget.onPharmacySelected!(result);
      return;
    }
    // Navigates to PharmacyDetailsScreen for the chosen pharmacy carrying forward search query
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PharmacyDetailsScreen(
          pharmacyId: result.pharmacy.id,
          pharmacy: result.pharmacy,
          repository: widget.pharmacyDetailsRepository,
          medicineApiService: widget.medicineApiService,
          preloadCartForDemo: false,
          initialSearchQuery: currentSearchQuery,
        ),
      ),
    );
  }

  void _showCartSheet(BuildContext context, CustomerCartCubit cartCubit) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return BlocBuilder<CustomerCartCubit, CustomerCartState>(
          bloc: cartCubit,
          builder: (context, cartState) {
            return CartBottomSheetWidget(
              cart: cartState.items,
              totalAmount: cartState.grandTotal,
              onIncrement: (cartItem) {
                cartCubit.incrementQuantity(
                  '${cartItem.pharmacyId}_${cartItem.item.id}',
                );
              },
              onDecrement: (cartItem) {
                cartCubit.decrementQuantity(
                  '${cartItem.pharmacyId}_${cartItem.item.id}',
                );
              },
              onCheckout: () {
                Navigator.pop(sheetContext);
                if (!CustomerAuthHelper.ensureAuthenticated(
                  context,
                  message: 'يرجى تسجيل الدخول لإتمام الطلب',
                )) {
                  return;
                }
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CustomerCartScreen()),
                );
              },
              onCheckoutSelected: (selectedPharmacies, total) {
                cartCubit.setSelectedPharmacies(selectedPharmacies);
                Navigator.pop(sheetContext);
                if (!CustomerAuthHelper.ensureAuthenticated(
                  context,
                  message: 'يرجى تسجيل الدخول لإتمام الطلب',
                )) {
                  return;
                }
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CustomerCartScreen()),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _LocationRequiredView extends StatelessWidget {
  final bool isLoading;
  final String? errorCode;
  final String? errorMessage;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;

  const _LocationRequiredView({
    required this.isLoading,
    required this.errorCode,
    required this.errorMessage,
    required this.onRetry,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final message = switch (errorCode) {
      'disabled' => l10n.locationServicesDisabled,
      'denied' => l10n.locationPermissionDenied,
      'permanentlyDenied' => l10n.locationPermissionPermanentlyDenied,
      'unavailable' => l10n.locationRequestFailed(errorMessage ?? ''),
      _ => l10n.locationRequired,
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.location_searching_rounded,
              size: 48,
              color: Color(0xFF005C53),
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            if (isLoading)
              const CircularProgressIndicator()
            else ...[
              FilledButton(
                onPressed: onRetry,
                child: Text(
                  errorCode == null ? l10n.useMyLocation : l10n.retryLocation,
                ),
              ),
              if (errorCode == 'disabled' ||
                  errorCode == 'denied' ||
                  errorCode == 'permanentlyDenied')
                TextButton(
                  onPressed: onOpenSettings,
                  child: Text(l10n.openSettings),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

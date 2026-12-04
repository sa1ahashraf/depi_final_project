import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:depi_final_project/core/routing/app_router.dart';
import 'package:depi_final_project/core/widgets/feedback/app_feedback.dart';
import 'package:depi_final_project/core/utils/localized_currency.dart';
import 'package:depi_final_project/features/chat/data/datasources/firestore_chat_data_source.dart';
import 'package:depi_final_project/features/chat/logic/cubits/chat_cubit.dart';
import 'package:depi_final_project/features/customer/cart/logic/cubits/customer_cart_cubit.dart';
import 'package:depi_final_project/features/customer/cart/logic/cubits/customer_cart_state.dart';
import 'package:depi_final_project/features/customer/cart/presentation/screens/customer_cart_screen.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/firebase_pharmacy_details_repository.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/pharmacy_details_repository.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/pharmacy_review_repository.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/logic/cubits/pharmacy_details_cubit.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/logic/cubits/pharmacy_details_state.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/presentation/widgets/cart_bottom_sheet_widget.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/presentation/widgets/categories_bar_widget.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/presentation/widgets/floating_cart_bar.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/presentation/widgets/live_inventory_header.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/presentation/widgets/medicine_card_widget.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/presentation/widgets/medicine_search_bar.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/presentation/widgets/missing_medicine_card.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/presentation/widgets/pharmacy_header_widget.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/presentation/widgets/pharmacy_info_card.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/presentation/widgets/pharmacy_reviews_section.dart';
import 'package:depi_final_project/features/customer/shared/customer_auth_helper.dart';
import 'package:depi_final_project/features/customer/shared/services/medicine_api_service.dart';
import 'package:depi_final_project/features/customer/shared/widgets/customer_bottom_nav_bar.dart';

class PharmacyDetailsScreen extends StatelessWidget {
  final String pharmacyId;
  final PharmacyDetailModel? pharmacy;
  final PharmacyDetailsRepository? repository;
  final PharmacyReviewRepository? reviewRepository;
  final MedicineApiService? medicineApiService;
  final bool preloadCartForDemo;
  final String initialSearchQuery;

  const PharmacyDetailsScreen({
    super.key,
    this.pharmacyId = 'pharmacy_al_nour',
    this.pharmacy,
    this.repository,
    this.reviewRepository,
    this.medicineApiService,
    this.preloadCartForDemo = false,
    this.initialSearchQuery = '',
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final repo = repository ?? FirebasePharmacyDetailsRepository();
        final cubit = PharmacyDetailsCubit(
          repository: repo,
          medicineApiService: medicineApiService,
          pharmacyId: pharmacyId,
          initialPharmacy: pharmacy,
          initialSearchQuery: initialSearchQuery,
        );
        cubit.loadPharmacyDetails(pharmacyId);

        // Preload cart matching screenshot when explicitly requested in tests
        if (preloadCartForDemo) {
          cubit.setCartPreloadedForDemo();
        }
        return cubit;
      },
      child: _PharmacyDetailsView(
        pharmacyId: pharmacyId,
        reviewRepository: reviewRepository,
      ),
    );
  }
}

class _PharmacyDetailsView extends StatefulWidget {
  final String pharmacyId;
  final PharmacyReviewRepository? reviewRepository;

  const _PharmacyDetailsView({
    required this.pharmacyId,
    this.reviewRepository,
  });

  @override
  State<_PharmacyDetailsView> createState() => _PharmacyDetailsViewState();
}

class _PharmacyDetailsViewState extends State<_PharmacyDetailsView> {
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
    CustomerAuthHelper.maybeWatch(context);

    CustomerCartCubit? cartCubit;
    try {
      cartCubit = context.watch<CustomerCartCubit>();
    } catch (_) {
      cartCubit = null;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFAFCFC),
      bottomNavigationBar: const CustomerBottomNavBar(currentIndex: 1),
      body: SafeArea(
        child: BlocConsumer<PharmacyDetailsCubit, PharmacyDetailsState>(
          listener: (context, state) {
            if (state.status == PharmacyDetailsStatus.error &&
                state.errorMessage != null) {
              AppFeedback.showSnackBar(
                context,
                state.errorMessage!,
                type: FeedbackType.error,
              );
            }
          },
          builder: (context, state) {
            final pharmacy = state.pharmacy;
            if (pharmacy == null) {
              return Center(
                child:
                    state.status == PharmacyDetailsStatus.loading ||
                        state.status == PharmacyDetailsStatus.initial
                    ? const CircularProgressIndicator()
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            state.errorMessage ?? 'تعذر تحميل بيانات الصيدلية',
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: () => context
                                .read<PharmacyDetailsCubit>()
                                .loadPharmacyDetails(widget.pharmacyId),
                            child: const Text('إعادة المحاولة'),
                          ),
                        ],
                      ),
              );
            }
            final items = state.filteredItems;

            return Column(
              children: [
                // Top Header (Pharmacy Name, Rating, Distance, Chat Button)
                PharmacyHeaderWidget(
                  pharmacy: pharmacy,
                  onBack: () => Navigator.of(context).maybePop(),
                  onChat: () => _openChat(context, pharmacy.id),
                ),

                // Scrollable Content
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      // Pharmacy Info Card (License, Address, Payment badges)
                      SliverToBoxAdapter(
                        child: PharmacyInfoCard(pharmacy: pharmacy),
                      ),

                      SliverToBoxAdapter(
                        child: PharmacyReviewsSection(
                          pharmacyId: pharmacy.id,
                          rating: pharmacy.rating,
                          reviewCount: pharmacy.reviewCount,
                          repository: widget.reviewRepository,
                        ),
                      ),

                      // Search bar to find any medicine in pharmacy
                      SliverToBoxAdapter(
                        child: MedicineSearchBar(
                          initialQuery: state.searchQuery,
                          onSearchChanged: (query) {
                            context
                                .read<PharmacyDetailsCubit>()
                                .updateSearchQuery(query);
                          },
                          onClear: () {
                            context.read<PharmacyDetailsCubit>().clearSearch();
                          },
                        ),
                      ),

                      const SliverToBoxAdapter(child: SizedBox(height: 6)),

                      // Category Filter Pills Bar
                      SliverToBoxAdapter(
                        child: CategoriesBarWidget(
                          categories: state.categories,
                          selectedCategory: state.selectedCategory,
                          onCategorySelected: (category) {
                            context.read<PharmacyDetailsCubit>().selectCategory(
                              category,
                            );
                          },
                        ),
                      ),

                      // Live Inventory Header (Real-time badge)
                      const SliverToBoxAdapter(child: LiveInventoryHeader()),

                      // Medicines List
                      if (items.isEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40.0),
                            child: Center(
                              child: Text(
                                state.searchQuery.isNotEmpty
                                    ? 'لا توجد أدوية مطابقة للبحث عن "${state.searchQuery}"'
                                    : 'لا توجد أدوية متوفرة في هذا القسم حالياً',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: const Color(0xFF64748B)),
                              ),
                            ),
                          ),
                        )
                      else
                        SliverList(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final item = items[index];
                            return MedicineCardWidget(
                              item: item,
                              onAddToCart: () {
                                if (!CustomerAuthHelper.ensureAuthenticated(
                                  context,
                                  message: 'يرجى تسجيل الدخول لإضافة الأدوية إلى السلة',
                                )) {
                                  return;
                                }
                                final added = context
                                    .read<PharmacyDetailsCubit>()
                                    .addToCart(item);
                                if (cartCubit != null) {
                                  cartCubit.addToCart(item, pharmacy);
                                }
                                if (added) {
                                  AppFeedback.showSnackBar(
                                    context,
                                    'تمت إضافة ${item.name} إلى السلة من ${pharmacy.name}',
                                    type: FeedbackType.success,
                                  );
                                } else {
                                  AppFeedback.showSnackBar(
                                    context,
                                    'هذا الدواء غير متوفر حالياً في الصيدلية',
                                    type: FeedbackType.error,
                                  );
                                }
                              },
                            );
                          }, childCount: items.length),
                        ),

                      // Missing Medicine Help Banner
                      SliverToBoxAdapter(
                        child: MissingMedicineCard(
                          onChatPressed: () => _openChat(context, pharmacy.id),
                        ),
                      ),

                      // Bottom Padding so content isn't obscured by floating cart bar
                      const SliverToBoxAdapter(child: SizedBox(height: 90)),
                    ],
                  ),
                ),

                // Sticky Bottom Cart Bar (Calculates from shared multi-pharmacy cart if available)
                _buildFloatingCartBar(context, state, cartCubit),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildFloatingCartBar(
    BuildContext context,
    PharmacyDetailsState state,
    CustomerCartCubit? cartCubit,
  ) {
    final int count = cartCubit != null && cartCubit.state.isNotEmpty
        ? cartCubit.state.totalItemCount
        : state.cartItemCount;
    final double total = cartCubit != null && cartCubit.state.isNotEmpty
        ? cartCubit.state.grandTotal
        : state.cartTotal;

    if (count <= 0) return const SizedBox.shrink();

    return FloatingCartBar(
      totalAmount: total,
      itemCount: count,
      onViewCart: () => _showCartSheet(context, state, cartCubit),
    );
  }

  Future<void> _openChat(BuildContext context, String pharmacyId) async {
    if (!CustomerAuthHelper.ensureAuthenticated(
      context,
      message: 'يرجى تسجيل الدخول للتواصل مع الصيدلية',
    )) {
      return;
    }

    try {
      final chat = await context.read<ChatCubit>().startOrGetConversation(
        pharmacyId,
      );
      if (context.mounted) {
        context.push('${AppRoutes.chats}/${chat.id}');
      }
    } on ChatException catch (error) {
      if (context.mounted) {
        AppFeedback.showSnackBar(
          context,
          error.message,
          type: FeedbackType.error,
        );
      }
    } on FirebaseException catch (error) {
      if (!context.mounted) return;
      final message = error.code == 'permission-denied'
          ? 'ليس لديك صلاحية لبدء المحادثة'
          : 'تعذر بدء المحادثة، تحقق من الاتصال وحاول مرة أخرى';
      AppFeedback.showSnackBar(context, message, type: FeedbackType.error);
    }
  }

  void _showCartSheet(
    BuildContext context,
    PharmacyDetailsState state,
    CustomerCartCubit? cartCubit,
  ) {
    final localCubit = context.read<PharmacyDetailsCubit>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        if (cartCubit != null) {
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
                  localCubit.addToCart(cartItem.item);
                },
                onDecrement: (cartItem) {
                  cartCubit.decrementQuantity(
                    '${cartItem.pharmacyId}_${cartItem.item.id}',
                  );
                  localCubit.removeFromCart(cartItem.item);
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
                    MaterialPageRoute(
                      builder: (_) => const CustomerCartScreen(),
                    ),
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
                    MaterialPageRoute(
                      builder: (_) => const CustomerCartScreen(),
                    ),
                  );
                },
              );
            },
          );
        }

        return BlocProvider.value(
          value: localCubit,
          child: BlocBuilder<PharmacyDetailsCubit, PharmacyDetailsState>(
            builder: (context, liveState) {
              return CartBottomSheetWidget(
                cart: liveState.cart,
                totalAmount: liveState.cartTotal,
                onIncrement: (cartItem) => localCubit.addToCart(cartItem.item),
                onDecrement: (cartItem) =>
                    localCubit.removeFromCart(cartItem.item),
                onCheckout: () {
                  Navigator.pop(sheetContext);
                  AppFeedback.showSnackBar(
                    context,
                    'جاري الانتقال لإتمام الطلب بقيمة ${context.formatEgp(liveState.cartTotal)}',
                    type: FeedbackType.success,
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}

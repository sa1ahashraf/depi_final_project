import 'package:flutter/material.dart';
import 'package:depi_final_project/core/localization/locale_switcher.dart';
import 'package:depi_final_project/l10n/generated/app_localizations.dart';

class SearchHeaderWidget extends StatelessWidget {
  final VoidCallback? onBack;
  final VoidCallback? onChangeLocation;
  final VoidCallback? onOpenCart;
  final int cartItemCount;
  final VoidCallback? onOpenOrders;
  final int activeOrdersCount;
  final bool isAuthenticated;
  final String? userName;
  final String? userEmail;
  final String? locationLabel;
  final VoidCallback? onSignOut;
  final VoidCallback? onSignIn;

  const SearchHeaderWidget({
    super.key,
    this.onBack,
    this.onChangeLocation,
    this.onOpenCart,
    this.cartItemCount = 0,
    this.onOpenOrders,
    this.activeOrdersCount = 0,
    this.isAuthenticated = false,
    this.userName,
    this.userEmail,
    this.locationLabel,
    this.onSignOut,
    this.onSignIn,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1)),
      ),
      child: Column(
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: const LocaleSwitcher(),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (onBack != null && Navigator.of(context).canPop())
                IconButton(
                  onPressed: onBack,
                  icon: Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Icons.arrow_forward_ios
                        : Icons.arrow_back_ios,
                    size: 20,
                  ),
                  color: const Color(0xFF0F172A),
                  tooltip: l10n.back,
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            l10n.pharmacySearchTitle,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF0F172A),
                                  fontSize: 18,
                                ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF10B981),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                l10n.liveNow,
                                style: const TextStyle(
                                  color: Color(0xFF10B981),
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Tooltip(
                      message: l10n.useMyLocation,
                      child: InkWell(
                        onTap: onChangeLocation,
                        borderRadius: BorderRadius.circular(4),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2.0),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 14,
                                color: Color(0xFF005C53),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  locationLabel ?? l10n.locationNotSet,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: const Color(0xFF64748B),
                                        fontSize: 12,
                                      ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (isAuthenticated &&
                        ((userName ?? '').isNotEmpty ||
                            (userEmail ?? '').isNotEmpty)) ...[
                      const SizedBox(height: 2),
                      Text(
                        l10n.userGreeting(
                          (userName != null && userName!.isNotEmpty)
                              ? userName!
                              : userEmail!,
                        ),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF005C53),
                          fontWeight: FontWeight.w600,
                          fontSize: 11.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if (onOpenOrders != null)
                IconButton(
                  onPressed: onOpenOrders,
                  tooltip: l10n.myOrders,
                  padding: const EdgeInsets.all(6),
                  constraints: const BoxConstraints(),
                  icon: Badge(
                    isLabelVisible: activeOrdersCount > 0,
                    label: Text('$activeOrdersCount'),
                    child: const Icon(
                      Icons.receipt_long_outlined,
                      color: Color(0xFF005C53),
                      size: 22,
                    ),
                  ),
                ),
              if (onOpenCart != null) ...[
                const SizedBox(width: 4),
                IconButton(
                  onPressed: onOpenCart,
                  tooltip: l10n.cart,
                  padding: const EdgeInsets.all(6),
                  constraints: const BoxConstraints(),
                  icon: Badge(
                    isLabelVisible: cartItemCount > 0,
                    label: Text('$cartItemCount'),
                    child: const Icon(
                      Icons.shopping_cart_outlined,
                      color: Color(0xFF005C53),
                      size: 22,
                    ),
                  ),
                ),
              ],
              if (isAuthenticated && onSignOut != null) ...[
                const SizedBox(width: 4),
                PopupMenuButton<String>(
                  tooltip: l10n.account,
                  padding: const EdgeInsets.all(6),
                  icon: const Icon(
                    Icons.account_circle_outlined,
                    color: Color(0xFF005C53),
                    size: 24,
                  ),
                  onSelected: (value) {
                    if (value == 'orders') {
                      onOpenOrders?.call();
                    } else if (value == 'logout') {
                      onSignOut?.call();
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem<String>(
                      enabled: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            (userName != null && userName!.isNotEmpty)
                                ? userName!
                                : l10n.customerAccount,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                              fontSize: 13,
                            ),
                          ),
                          if (userEmail != null && userEmail!.isNotEmpty)
                            Text(
                              userEmail!,
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const PopupMenuDivider(),
                    if (onOpenOrders != null)
                      PopupMenuItem<String>(
                        value: 'orders',
                        child: Row(
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 18,
                              color: Color(0xFF005C53),
                            ),
                            const SizedBox(width: 8),
                            Text(l10n.myOrders),
                          ],
                        ),
                      ),
                    PopupMenuItem<String>(
                      value: 'logout',
                      child: Row(
                        children: [
                          Icon(
                            Icons.logout_rounded,
                            size: 18,
                            color: Color(0xFFDC2626),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.signOut,
                            style: TextStyle(color: Color(0xFFDC2626)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ] else if (!isAuthenticated && onSignIn != null) ...[
                const SizedBox(width: 4),
                IconButton(
                  onPressed: onSignIn,
                  tooltip: l10n.signIn,
                  padding: const EdgeInsets.all(6),
                  constraints: const BoxConstraints(),
                  icon: const Icon(
                    Icons.login_rounded,
                    color: Color(0xFF005C53),
                    size: 22,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

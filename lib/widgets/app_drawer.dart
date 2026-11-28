import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_brt_bub/config/app_colors.dart';
import 'package:flutter_application_brt_bub/localization/app_language.dart';
import 'package:flutter_application_brt_bub/pages/auth/login_page.dart';
import 'package:flutter_application_brt_bub/pages/bus/bus_api_page.dart';
import 'package:flutter_application_brt_bub/pages/bus/bus_page.dart';
import 'package:flutter_application_brt_bub/pages/bus/gate_scanner_page.dart';
import 'package:flutter_application_brt_bub/pages/bus/ticket_success_page.dart';
import 'package:flutter_application_brt_bub/pages/profile/edit_profile_page.dart';
import 'package:flutter_application_brt_bub/pages/profile/history_page.dart';
import 'package:flutter_application_brt_bub/pages/profile/payment_methods_page.dart';
import 'package:flutter_application_brt_bub/pages/profile/privacy_policy_page.dart';
import 'package:flutter_application_brt_bub/pages/profile/profile_page.dart';
import 'package:flutter_application_brt_bub/pages/profile/settings_page.dart';

enum AppDrawerItem {
  home,
  myTickets,
  history,
  busSchedule,
  gateScanner,
  paymentMethods,
  profile,
  settings,
  privacy,
}

class AppDrawer extends StatefulWidget {
  final AppDrawerItem activeItem;

  const AppDrawer({super.key, this.activeItem = AppDrawerItem.home});

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  String _userName = 'Hannalong Savayvanh';
  String _userEmail = 'toppy20003@brtlaos.com';
  File? _profileImage;
  bool _showAccountOptions = false;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    final authUser = FirebaseAuth.instance.currentUser;

    final savedName =
        prefs.getString('user_profile_name') ??
        authUser?.displayName ??
        'Hannalong Savayvanh';
    final savedEmail =
        prefs.getString('user_profile_email') ??
        authUser?.email ??
        'toppy20003@brtlaos.com';
    final savedImagePath = prefs.getString('user_profile_image_path');

    if (mounted) {
      setState(() {
        _userName = savedName;
        _userEmail = savedEmail;
        if (savedImagePath != null && File(savedImagePath).existsSync()) {
          _profileImage = File(savedImagePath);
        } else {
          _profileImage = null;
        }
      });
    }
  }

  void _navigateTo(AppDrawerItem item, Widget page) {
    Navigator.pop(context); // ปิด Drawer ก่อน
    if (item == widget.activeItem) return;

    if (item == AppDrawerItem.home) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => page),
        (route) => false,
      );
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    }
  }

  void _showLogoutConfirmDialog() {
    final rootContext = context;
    showDialog(
      context: rootContext,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(tr('logout')),
        content: Text(tr('logout_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr('cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.white,
            ),
            onPressed: () async {
              Navigator.pop(dialogContext);
              await FirebaseAuth.instance.signOut();
              if (!rootContext.mounted) return;
              Navigator.of(rootContext).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginPage()),
                (route) => false,
              );
            },
            child: Text(tr('confirm')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: appLanguageNotifier,
      builder: (context, currentLang, _) {
        return Drawer(
          backgroundColor: AppColors.white,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ================= HEADER (Profile Avatar + Name + Email) =================
                InkWell(
                  onTap: () {
                    setState(() {
                      _showAccountOptions = !_showAccountOptions;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 12, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ຮູບໂປຣໄຟລ໌ວົງມົນ
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: AppColors.infoNavy,
                          backgroundImage: _profileImage != null
                              ? FileImage(_profileImage!)
                              : null,
                          child: _profileImage == null
                              ? const Icon(
                                  Icons.person,
                                  size: 34,
                                  color: AppColors.white,
                                )
                              : null,
                        ),
                        const SizedBox(height: 16),

                        // ຊື່ຜູ້ໃຊ້
                        Text(
                          _userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),

                        // ອີເມວ + ປຸ່ມ Dropdown
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _userEmail,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            Icon(
                              _showAccountOptions
                                  ? Icons.arrow_drop_up
                                  : Icons.arrow_drop_down,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const Divider(height: 1, color: AppColors.divider),

                // ================= MENU ITEMS =================
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: _showAccountOptions
                        ? [
                            _buildDrawerItem(
                              icon: Icons.edit_outlined,
                              label: tr('edit_profile'),
                              isSelected: false,
                              onTap: () async {
                                Navigator.pop(context);
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const EditProfilePage(),
                                  ),
                                );
                              },
                            ),
                            _buildDrawerItem(
                              icon: Icons.logout_rounded,
                              label: tr('logout'),
                              isSelected: false,
                              isDestructive: true,
                              onTap: () {
                                Navigator.pop(context);
                                _showLogoutConfirmDialog();
                              },
                            ),
                          ]
                        : [
                            _buildDrawerItem(
                              icon: Icons.home_rounded,
                              label: tr('home_nav'),
                              isSelected:
                                  widget.activeItem == AppDrawerItem.home,
                              onTap: () => _navigateTo(
                                AppDrawerItem.home,
                                const BusPage(total: 7000),
                              ),
                            ),
                            _buildDrawerItem(
                              icon: Icons.confirmation_number_rounded,
                              label: tr('my_tickets_title'),
                              isSelected:
                                  widget.activeItem == AppDrawerItem.myTickets,
                              onTap: () => _navigateTo(
                                AppDrawerItem.myTickets,
                                const SuccessPage(total: 7000, qty: 1),
                              ),
                            ),
                            _buildDrawerItem(
                              icon: Icons.history_rounded,
                              label: tr('purchase_history'),
                              isSelected:
                                  widget.activeItem == AppDrawerItem.history,
                              onTap: () => _navigateTo(
                                AppDrawerItem.history,
                                const HistoryPage(),
                              ),
                            ),
                            _buildDrawerItem(
                              icon: Icons.directions_bus_rounded,
                              label: tr('bus_api_title'),
                              isSelected:
                                  widget.activeItem ==
                                  AppDrawerItem.busSchedule,
                              onTap: () => _navigateTo(
                                AppDrawerItem.busSchedule,
                                const BUS(total: 7000),
                              ),
                            ),
                            _buildDrawerItem(
                              icon: Icons.qr_code_scanner_rounded,
                              label: tr('gate_scanner_title'),
                              isSelected:
                                  widget.activeItem ==
                                  AppDrawerItem.gateScanner,
                              onTap: () => _navigateTo(
                                AppDrawerItem.gateScanner,
                                const GateScannerPage(),
                              ),
                            ),
                            _buildDrawerItem(
                              icon: Icons.credit_card_rounded,
                              label: tr('payment_method'),
                              isSelected:
                                  widget.activeItem ==
                                  AppDrawerItem.paymentMethods,
                              onTap: () => _navigateTo(
                                AppDrawerItem.paymentMethods,
                                const AccountPaymentPage(),
                              ),
                            ),
                            _buildDrawerItem(
                              icon: Icons.person_rounded,
                              label: tr('profile_title'),
                              isSelected:
                                  widget.activeItem == AppDrawerItem.profile,
                              onTap: () => _navigateTo(
                                AppDrawerItem.profile,
                                const ProfilePage(),
                              ),
                            ),
                            _buildDrawerItem(
                              icon: Icons.settings_rounded,
                              label: tr('system_settings'),
                              isSelected:
                                  widget.activeItem == AppDrawerItem.settings,
                              onTap: () => _navigateTo(
                                AppDrawerItem.settings,
                                const SettingsPage(),
                              ),
                            ),
                            _buildDrawerItem(
                              icon: Icons.privacy_tip_outlined,
                              label: tr('privacy_policy_title'),
                              isSelected:
                                  widget.activeItem == AppDrawerItem.privacy,
                              onTap: () => _navigateTo(
                                AppDrawerItem.privacy,
                                const PrivacyPolicyPage(),
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 6),
                              child: Divider(
                                height: 1,
                                color: AppColors.divider,
                              ),
                            ),
                            _buildDrawerItem(
                              icon: Icons.logout_rounded,
                              label: tr('logout'),
                              isSelected: false,
                              isDestructive: true,
                              onTap: () {
                                Navigator.pop(context);
                                _showLogoutConfirmDialog();
                              },
                            ),
                          ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final Color activeColor = AppColors.primary;
    final Color iconColor = isDestructive
        ? AppColors.error
        : (isSelected ? activeColor : AppColors.textSlate);
    final Color textColor = isDestructive
        ? AppColors.error
        : (isSelected ? activeColor : AppColors.textPrimary);

    return Padding(
      padding: const EdgeInsets.only(right: 12, top: 2, bottom: 2),
      child: Material(
        color: isSelected
            ? AppColors.primary.withValues(alpha: 0.14)
            : AppColors.transparent,
        borderRadius: const BorderRadius.horizontal(right: Radius.circular(8)),
        child: InkWell(
          onTap: onTap,
          borderRadius: const BorderRadius.horizontal(
            right: Radius.circular(8),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              children: [
                Icon(icon, color: iconColor, size: 24),
                const SizedBox(width: 24),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: textColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

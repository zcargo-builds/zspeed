import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';
import 'package:z_speed/components/map_location_picker.dart';
import 'package:z_speed/features/auth/cubit/auth_cubit.dart';
import 'package:z_speed/features/customer/model/saved_address.dart';
import 'package:z_speed/features/customer/widgets/address_details_dialog.dart';
import 'package:z_speed/l10n/app_localizations.dart';

class SavedAddressesScreen extends StatelessWidget {
  const SavedAddressesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const Color brandOrange = Color(0xFFF35535);
    const Color brandYellow = Color(0xFFFF9800);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final authCubit = context.watch<AuthCubit>();
    final user = authCubit.state.user;

    if (user == null) {
      return Scaffold(
        body: Center(
          child: Text(AppLocalizations.of(context)!.pleaseLogin),
        ),
      );
    }

    final addresses = user.savedAddresses;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppLocalizations.of(context)!.savedAddresses,
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 18,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [brandOrange, brandYellow],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: addresses.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.location_off,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppLocalizations.of(context)!.noAddressesSavedYet,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => _onAddNewAddress(context, authCubit),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: brandOrange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.add_location_alt_outlined),
                    label: Text(AppLocalizations.of(context)!.addNew),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: addresses.length,
              itemBuilder: (context, index) {
                final addr = addresses[index];
                final details = <String>[];
                if (addr.building != null && addr.building!.isNotEmpty) {
                  details.add(addr.building!);
                }
                if (addr.floor != null && addr.floor!.isNotEmpty) {
                  details.add(addr.floor!);
                }
                if (addr.apartment != null && addr.apartment!.isNotEmpty) {
                  details.add(addr.apartment!);
                }

                return Card(
                  margin: const EdgeInsetsDirectional.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: isDark
                        ? const BorderSide(color: Color(0xFF2A2F40))
                        : BorderSide.none,
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    onTap: () => _onEditAddress(context, authCubit, addr),
                    leading: CircleAvatar(
                      backgroundColor:
                          brandOrange.withValues(alpha: 0.12),
                      child: const Icon(
                        Icons.location_on,
                        color: brandOrange,
                      ),
                    ),
                    title: Text(
                      addr.label,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          addr.address,
                          style: TextStyle(
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : Colors.grey.shade600,
                          ),
                        ),
                        if (details.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            details.join(' • '),
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? const Color(0xFF64748B)
                                  : Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ],
                    ),
                    trailing: PopupMenuButton<String>(
                      icon: Icon(
                        Icons.more_horiz,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : Colors.grey.shade600,
                      ),
                      onSelected: (value) {
                        if (value == 'edit') {
                          _onEditAddress(context, authCubit, addr);
                        } else if (value == 'delete') {
                          authCubit.removeSavedAddress(addr.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                AppLocalizations.of(context)!
                                    .addressRemoved(addr.label),
                              ),
                            ),
                          );
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              const Icon(Icons.edit_outlined, size: 20),
                              const SizedBox(width: 8),
                              Text(AppLocalizations.of(context)!.edit),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              const Icon(
                                Icons.delete_outline,
                                size: 20,
                                color: Colors.red,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                AppLocalizations.of(context)!.delete,
                                style: const TextStyle(color: Colors.red),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _onAddNewAddress(context, authCubit),
        backgroundColor: brandOrange,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          AppLocalizations.of(context)!.addNew,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Future<void> _onAddNewAddress(
    BuildContext context,
    AuthCubit authCubit,
  ) async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => const MapLocationPicker(
          enforceDeliveryZone: true,
        ),
      ),
    );

    if (result != null && context.mounted) {
      final address = (result['address'] as String?) ?? '';
      final lat = (result['lat'] as num?)?.toDouble() ?? 0.0;
      final lng = (result['lng'] as num?)?.toDouble() ?? 0.0;

      final savedAddress = await AddressDetailsDialog.show(
        context,
        initialLocation: LatLng(lat, lng),
        initialAddress: address,
        enforceDeliveryZone: true,
      );

      if (savedAddress != null && context.mounted) {
        await authCubit.addSavedAddress(savedAddress);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.addressAdded(savedAddress.label),
              ),
            ),
          );
        }
      }
    }
  }

  Future<void> _onEditAddress(
    BuildContext context,
    AuthCubit authCubit,
    SavedAddress addr,
  ) async {
    final lat = addr.latitude != 0.0 ? addr.latitude : 30.0444;
    final lng = addr.longitude != 0.0 ? addr.longitude : 31.2357;

    final updatedAddr = await AddressDetailsDialog.show(
      context,
      initialLocation: LatLng(lat, lng),
      initialAddress: addr.address,
      existingAddress: addr,
      enforceDeliveryZone: true,
    );

    if (updatedAddr != null && context.mounted) {
      await authCubit.addSavedAddress(updatedAddr);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.addressAdded(updatedAddr.label),
            ),
          ),
        );
      }
    }
  }
}

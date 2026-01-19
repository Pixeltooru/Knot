import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/utils/logger.dart';
import '../providers/contact_provider.dart';

/// Controller for add contact screen business logic
class AddContactController {
  final WidgetRef ref;
  final BuildContext context;

  AddContactController(this.ref, this.context);

  /// Check if contacts permission is granted
  Future<bool> hasContactsPermission() async {
    final status = await Permission.contacts.status;
    AppLogger.d('Contacts permission status: $status', 'AddContact');
    return status.isGranted;
  }

  /// Request contacts permission
  Future<bool> requestContactsPermission() async {
    AppLogger.ui('AddContactController: Requesting contacts permission');
    
    final status = await Permission.contacts.request();
    
    if (status.isGranted) {
      AppLogger.d('Contacts permission granted', 'AddContact');
      return true;
    } else if (status.isPermanentlyDenied) {
      AppLogger.w('Contacts permission permanently denied', 'AddContact');
      await openAppSettings();
      return false;
    } else {
      AppLogger.w('Contacts permission denied', 'AddContact');
      return false;
    }
  }

  /// Load phone contacts and find users with accounts
  Future<List<Map<String, dynamic>>> loadPhoneContacts() async {
    AppLogger.ui('AddContactController: Loading phone contacts');
    
    try {
      // Note: To implement actual phone contacts loading, you need to:
      // 1. Add contacts_service package to pubspec.yaml
      // 2. Request contacts permission (already implemented above)
      // 3. Load contacts using contacts_service
      // 4. Query the server to check which contacts have accounts
      
      // Example implementation (requires contacts_service package):
      // import 'package:contacts_service/contacts_service.dart';
      // 
      // if (!await hasContactsPermission()) {
      //   final granted = await requestContactsPermission();
      //   if (!granted) {
      //     throw Exception('Contacts permission denied');
      //   }
      // }
      // 
      // final contacts = await ContactsService.getContacts();
      // final phoneNumbers = contacts
      //     .where((c) => c.phones?.isNotEmpty ?? false)
      //     .map((c) => c.phones!.first.value)
      //     .where((phone) => phone != null)
      //     .toList();
      // 
      // // Query server to find which contacts have accounts
      // final response = await apiService.checkContactsHaveAccounts(phoneNumbers);
      // 
      // return contacts.map((contact) {
      //   final phone = contact.phones?.first.value;
      //   final hasAccount = response.containsKey(phone);
      //   return {
      //     'name': contact.displayName ?? 'Unknown',
      //     'phone': phone,
      //     'hasAccount': hasAccount,
      //     'userId': hasAccount ? response[phone] : null,
      //   };
      // }).toList();
      
      // For now, return empty list since contacts_service is not installed
      AppLogger.w('Phone contacts loading not implemented - contacts_service package required', 'AddContact');
      return [];
    } catch (e, stackTrace) {
      AppLogger.e('Failed to load phone contacts', 'AddContact', e, stackTrace);
      rethrow;
    }
  }

  /// Search contacts by query
  List<Map<String, dynamic>> searchContacts(
    List<Map<String, dynamic>> contacts,
    String query,
  ) {
    if (query.isEmpty) return contacts;
    
    final lowerQuery = query.toLowerCase();
    return contacts.where((contact) {
      final name = (contact['name'] as String?)?.toLowerCase() ?? '';
      final phone = (contact['phone'] as String?)?.toLowerCase() ?? '';
      return name.contains(lowerQuery) || phone.contains(lowerQuery);
    }).toList();
  }

  /// Add contact by user ID
  Future<bool> addContactById(String userId) async {
    AppLogger.ui('AddContactController: Adding contact by ID: $userId');
    
    if (userId.isEmpty) {
      AppLogger.w('Attempted to add contact with empty ID', 'AddContact');
      return false;
    }

    try {
      final success = await ref.read(contactsProvider.notifier).addContact(userId);
      
      if (success) {
        AppLogger.d('Contact added successfully', 'AddContact');
      } else {
        AppLogger.w('Failed to add contact', 'AddContact');
      }
      
      return success;
    } catch (e, stackTrace) {
      AppLogger.e('Error adding contact', 'AddContact', e, stackTrace);
      return false;
    }
  }

  /// Add contact from phone contact
  Future<bool> addContactFromPhone(Map<String, dynamic> phoneContact) async {
    final userId = phoneContact['userId'] as String?;
    if (userId == null) return false;
    
    return await addContactById(userId);
  }
}

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'flashcard_page.dart';

class NotificationsPage extends StatefulWidget {
  final String uid;

  const NotificationsPage({super.key, required this.uid});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<Map<String, dynamic>> notifications = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    try {
      print(" Chargement des notifications pour user: ${widget.uid}");

      final snapshot = await FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: widget.uid)
          .get();

      final sortedDocs = snapshot.docs..sort((a, b) {
        final aDate = (a.data()['createdAt'] as Timestamp?)?.toDate() ?? DateTime(0);
        final bDate = (b.data()['createdAt'] as Timestamp?)?.toDate() ?? DateTime(0);
        return bDate.compareTo(aDate);
      });

      print(" ${sortedDocs.length} notifications trouvées");

      setState(() {
        notifications = sortedDocs.map((doc) {
          final data = doc.data();
          return {
            'id': doc.id,
            'title': data['title'] ?? '',
            'message': data['message'] ?? '',
            'type': data['type'] ?? 'info',
            'isRead': data['isRead'] ?? false,
            'word': data['word'] ?? '',
            'createdAt': data['createdAt'] != null
                ? (data['createdAt'] as Timestamp).toDate()
                : DateTime.now(),
          };
        }).toList();
        isLoading = false;
      });

      print(" Notifications chargées avec succès");

    } catch (e) {
      print(' Erreur chargement notifications: $e');
      setState(() => isLoading = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur chargement: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _navigateToWord(String word, BuildContext context) {
    // Fermer la page des notifications
    Navigator.pop(context);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FlashcardPage(selectedWord: word),
      ),
    );
  }


  void _navigateToWordAlternative(String word, BuildContext context) {
    Navigator.pop(context);


    Navigator.pop(context, word);
  }

  void _showWordDialog(String word, BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('📖 Mot à réviser'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                word,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              const Text(
                'C\'est le moment de réviser ce mot !',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _navigateToWord(word, context);
              },
              child: const Text('Réviser maintenant'),
            ),
          ],
        );
      },
    );
  }

  String _extractWordFromMessage(String message) {
    try {
      if (message.contains('réviser :')) {
        return message.split('réviser :').last.trim();
      }
      else if (message.contains('pour :')) {
        return message.split('pour :').last.trim();
      }
      else if (message.contains('temps de réviser :')) {
        return message.split('temps de réviser :').last.trim();
      }
      return '';
    } catch (e) {
      return '';
    }
  }

  Future<void> _markAsRead(String notificationId) async {
    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});

      setState(() {
        final index = notifications.indexWhere((n) => n['id'] == notificationId);
        if (index != -1) {
          notifications[index]['isRead'] = true;
        }
      });

      print("✅ Notification $notificationId marquée comme lue");

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Notification marquée comme lue')),
        );
      }
    } catch (e) {
      print('❌ Erreur marquer comme lu: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      final unreadNotifications = notifications.where((n) => !n['isRead']).toList();

      if (unreadNotifications.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Aucune notification à marquer comme lue')),
          );
        }
        return;
      }

      final batch = FirebaseFirestore.instance.batch();

      for (final notification in unreadNotifications) {
        final docRef = FirebaseFirestore.instance
            .collection('notifications')
            .doc(notification['id']);
        batch.update(docRef, {'isRead': true});
      }

      await batch.commit();

      setState(() {
        for (final notification in notifications) {
          notification['isRead'] = true;
        }
      });

      print("✅ ${unreadNotifications.length} notification(s) marquée(s) comme lue(s)");

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${unreadNotifications.length} notification(s) marquée(s) comme lue(s)'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('❌ Erreur marquer tout comme lu: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteNotification(String notificationId) async {
    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notificationId)
          .delete();

      setState(() {
        notifications.removeWhere((n) => n['id'] == notificationId);
      });

      print("🗑️ Notification $notificationId supprimée");

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notification supprimée'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      print('❌ Erreur suppression notification: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur suppression: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteAllReadNotifications() async {
    try {
      final readNotifications = notifications.where((n) => n['isRead']).toList();

      if (readNotifications.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Aucune notification lue à supprimer')),
          );
        }
        return;
      }

      final batch = FirebaseFirestore.instance.batch();

      for (final notification in readNotifications) {
        final docRef = FirebaseFirestore.instance
            .collection('notifications')
            .doc(notification['id']);
        batch.delete(docRef);
      }

      await batch.commit();

      setState(() {
        notifications.removeWhere((n) => n['isRead']);
      });

      print("🗑️ ${readNotifications.length} notification(s) lue(s) supprimée(s)");

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${readNotifications.length} notification(s) supprimée(s)'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      print('❌ Erreur suppression notifications lues: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur suppression: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _refreshNotifications() async {
    setState(() {
      isLoading = true;
    });
    await _loadNotifications();
  }

  Widget _buildNotificationIcon(String type) {
    switch (type) {
      case 'success':
        return const Icon(Icons.check_circle, color: Colors.green);
      case 'warning':
        return const Icon(Icons.warning, color: Colors.orange);
      case 'error':
        return const Icon(Icons.error, color: Colors.red);
      case 'review':
        return const Icon(Icons.school, color: Colors.blue);
      case 'urgent_review':
        return const Icon(Icons.access_time, color: Colors.orange);
      case 'daily_reminder':
        return const Icon(Icons.calendar_today, color: Colors.blue);
      case 'test':
        return const Icon(Icons.build, color: Colors.purple);
      default:
        return const Icon(Icons.info, color: Colors.grey);
    }
  }

  Color _getNotificationColor(String type) {
    switch (type) {
      case 'success':
        return Colors.green.shade50;
      case 'warning':
        return Colors.orange.shade50;
      case 'error':
        return Colors.red.shade50;
      case 'review':
        return Colors.blue.shade50;
      case 'urgent_review':
        return Colors.orange.shade100;
      case 'daily_reminder':
        return Colors.blue.shade100;
      case 'test':
        return Colors.purple.shade50;
      default:
        return Colors.grey.shade50;
    }
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = notifications.where((n) => !n['isRead']).length;
    final readCount = notifications.length - unreadCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: Colors.green,
        actions: [
          if (readCount > 0)
            IconButton(
              onPressed: _deleteAllReadNotifications,
              icon: const Icon(Icons.delete_sweep),
              tooltip: 'Supprimer les notifications lues',
            ),
          IconButton(
            onPressed: _refreshNotifications,
            icon: const Icon(Icons.refresh),
            tooltip: 'Rafraîchir',
          ),
          if (unreadCount > 0)
            IconButton(
              onPressed: _markAllAsRead,
              icon: const Icon(Icons.mark_email_read),
              tooltip: 'Tout marquer comme lu',
            ),
        ],
      ),
      body: isLoading
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Chargement des notifications...'),
          ],
        ),
      )
          : notifications.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.notifications_off, size: 80, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'Aucune notification',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Text(
              'User ID: ${widget.uid}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _refreshNotifications,
              child: const Text('Actualiser'),
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _refreshNotifications,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.grey[50],
              child: Row(
                children: [
                  const Icon(Icons.notifications, color: Colors.green),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$unreadCount non lue(s)',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        'Total: ${notifications.length} notifications',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  if (unreadCount > 0)
                    ElevatedButton(
                      onPressed: _markAllAsRead,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      child: const Text('Tout marquer comme lu'),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: notifications.length,
                itemBuilder: (context, index) {
                  final notification = notifications[index];
                  final isRead = notification['isRead'];

                  return Dismissible(
                    key: Key(notification['id']),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: Colors.red,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: const Icon(Icons.delete, color: Colors.white, size: 30),
                    ),
                    confirmDismiss: (direction) async {
                      if (direction == DismissDirection.endToStart) {
                        return await showDialog(
                          context: context,
                          builder: (BuildContext context) {
                            return AlertDialog(
                              title: const Text('Supprimer'),
                              content: const Text('Voulez-vous vraiment supprimer cette notification ?'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(false),
                                  child: const Text('Annuler'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(true),
                                  child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
                                ),
                              ],
                            );
                          },
                        );
                      }
                      return false;
                    },
                    onDismissed: (_) => _deleteNotification(notification['id']),
                    child: Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      elevation: 2,
                      color: isRead ? Colors.white : _getNotificationColor(notification['type']),
                      child: ListTile(
                        leading: _buildNotificationIcon(notification['type']),
                        title: Text(
                          notification['title'],
                          style: TextStyle(
                            fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                            color: isRead ? Colors.grey[600] : Colors.black87,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                notification['message'],
                                style: TextStyle(
                                  color: isRead ? Colors.grey : Colors.black54,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _formatDate(notification['createdAt']),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                        trailing: isRead
                            ? IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.grey),
                          onPressed: () => _deleteNotification(notification['id']),
                          tooltip: 'Supprimer',
                        )
                            : IconButton(
                          icon: const Icon(Icons.mark_email_read, color: Colors.green),
                          onPressed: () => _markAsRead(notification['id']),
                          tooltip: 'Marquer comme lu',
                        ),
                        // 🔥 CORRECTION: Navigation directe sans dialog
                        onTap: () {
                          // Marquer comme lu
                          _markAsRead(notification['id']);

                          // Navigation vers le mot si c'est une notification de révision
                          if (notification['type'] == 'review' ||
                              notification['type'] == 'reminder' ||
                              notification['type'] == 'urgent_review' ||
                              notification['type'] == 'success') {

                            // Récupérer le mot (stocké ou extrait du message)
                            final word = notification['word']?.isNotEmpty == true
                                ? notification['word']
                                : _extractWordFromMessage(notification['message']);

                            if (word.isNotEmpty) {
                              // 🔥 Navigation DIRECTE sans dialog
                              _navigateToWord(word, context);
                            } else {
                              // Fallback: montrer le dialog si pas de mot trouvé
                              _showWordDialog("Mot non trouvé", context);
                            }
                          }
                        },
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 1) return 'À l\'instant';
    if (difference.inMinutes < 60) return 'Il y a ${difference.inMinutes} min';
    if (difference.inHours < 24) return 'Il y a ${difference.inHours} h';
    if (difference.inDays < 7) return 'Il y a ${difference.inDays} j';
    if (difference.inDays < 30) return 'Il y a ${difference.inDays ~/ 7} sem';

    return 'Le ${date.day}/${date.month}/${date.year}';
  }
}
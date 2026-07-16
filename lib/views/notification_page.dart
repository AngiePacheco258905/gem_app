import 'package:flutter/material.dart';
import 'package:gem_app/services/notification_item.dart';
import 'package:gem_app/views/user_profile.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:gem_app/viewmodels/notification_viewmodel.dart';
import 'package:gem_app/views/post_detail_page.dart';



class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  @override
  void initState() {
    super.initState();
    // Inizializza timeago per la lingua italiana se non è già stato fatto a livello globale
    timeago.setLocaleMessages('it', timeago.ItMessages());
  }

  // Costruisce il widget per ogni tipo di notifica
  Widget _buildNotificationItem(
      BuildContext context, NotificationItem notification) {
    // Ottieni il ViewModel per chiamare markNotificationAsRead e getPostById
    final notificationViewModel = Provider.of<NotificationViewModel>(context, listen: false);

    // Gestione dell'URL dell'immagine profilo del mittente
    final String senderProfileImageUrl = notification.senderProfileImageUrl ?? '';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      elevation: notification.read ? 0 : 2, // Accede a 'read' da NotificationItem
      color: notification.read ? Colors.grey[100] : Colors.white,
      child: ListTile(
        leading: GestureDetector(
          onTap: () {
            // Naviga al profilo dell'utente che ha generato la notifica
            if (notification.senderId.isNotEmpty) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      UserProfilePage(userId: notification.senderId), // Accede a 'senderId' da NotificationItem
                ),
              );
            }
          },
          child: CircleAvatar(
            backgroundColor: Theme.of(context).primaryColor.withOpacity(0.2),
            backgroundImage: senderProfileImageUrl.isNotEmpty
                ? NetworkImage(senderProfileImageUrl)
                : null, // Usa l'immagine se disponibile
            child: senderProfileImageUrl.isEmpty
                ? Text(
                    notification.senderUsername.isNotEmpty
                        ? notification.senderUsername.substring(0, 1).toUpperCase()
                        : '?', // Accede a 'senderUsername' da NotificationItem
                    style: TextStyle(color: Theme.of(context).primaryColor),
                  )
                : null, // Se c'è un'immagine, non mostrare il testo
          ),
        ),
        title: RichText(
          text: TextSpan(
            style: DefaultTextStyle.of(context).style.copyWith(fontSize: 14),
            children: <TextSpan>[
              TextSpan(
                text: notification.senderUsername, // Accede a 'senderUsername' da NotificationItem
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              TextSpan(text: ' ${notification.message}'), // Accede a 'message' da NotificationItem
            ],
          ),
        ),
        subtitle: Text(
          // timeago.format richiede un DateTime.
          //.toDate() per convertirlo.
          notification.timestamp != null
              ? timeago.format(notification.timestamp!.toDate(), locale: 'it')
              : 'Data sconosciuta',
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
        trailing: notification.postImageUrl != null && // Accede a 'postImageUrl' da NotificationItem
                notification.postImageUrl!.isNotEmpty
            ? SizedBox(
                width: 50,
                height: 50,
                child: Image.network(
                  notification.postImageUrl!, // Accede a 'postImageUrl' da NotificationItem
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.cumulativeBytesLoaded /
                            loadingProgress.expectedTotalBytes!,
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) =>
                      const Center(child: Icon(Icons.image_not_supported, color: Colors.grey)),
                ),
              )
            : null,
        onTap: () async {
          // Marca come letta usando il ViewModel
          notificationViewModel.markNotificationAsRead(notification.id); // Accede a 'id' da NotificationItem

          // Naviga al post o al profilo a seconda del tipo di notifica
          if (notification.postId != null &&
              (notification.type == 'like' ||
                  notification.type == 'comment' ||
                  notification.type == 'new_post')) {
            // Recupera il post completo usando il ViewModel
            final post = await notificationViewModel.getPostById(notification.postId!);
            if (post != null) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PostDetailPage(post: post),
                ),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Post non trovato.')),
              );
            }
          } else if (notification.type == 'follow') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    UserProfilePage(userId: notification.senderId),
              ),
            );
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Usiamo Consumer per ricostruire il widget quando il ViewModel notifica cambiamenti.
    return Consumer<NotificationViewModel>(
      builder: (context, viewModel, child) {
        // Mostra un messaggio se l'utente non è loggato
        if (viewModel.currentUserId == null) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Notifiche'),
              backgroundColor: Colors.pink[100], // Colore coerente
            ),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  viewModel.errorMessage ?? 'Accedi per visualizzare le notifiche.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, color: Colors.grey),
                ),
              ),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Notifiche'),
            backgroundColor: Colors.pink[100],
          ),
          body: StreamBuilder<List<NotificationItem>>(
            // Lo stream viene dal ViewModel. Assicurati che NotificationViewModel
            // abbia una proprietà `notificationsStream` che restituisce Stream<List<NotificationItem>>.
            stream: viewModel.notificationsStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Errore: ${snapshot.error}'));
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text(
                      'Nessuna notifica per ora.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  ),
                );
              }

              final notifications = snapshot.data!; // 'notifications' è ora List<NotificationItem>

              return ListView.builder(
                itemCount: notifications.length,
                itemBuilder: (context, index) {
                  // Passa un NotificationItem al metodo _buildNotificationItem
                  return _buildNotificationItem(context, notifications[index]);
                },
              );
            },
          ),
        );
      },
    );
  }
}
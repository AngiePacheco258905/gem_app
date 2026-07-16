import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gem_app/views/notification_page.dart';
import 'package:gem_app/views/search_page.dart';
import 'package:gem_app/views/new_post_screen.dart';
import 'package:gem_app/views/user_profile.dart';
import 'package:gem_app/views/home_page.dart';


class NavigationIcons extends StatefulWidget {
  const NavigationIcons({super.key}); // Aggiunto super.key

  @override
  _NavigationIconsState createState() => _NavigationIconsState();
}

class _NavigationIconsState extends State<NavigationIcons> {
  int _selectedIndex = 0;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      const HomePage(),
      const SearchPage(),
      const NewPostScreen(),
      const NotificationPage(),
      UserProfilePage(userId: FirebaseAuth.instance.currentUser?.uid ?? ''),
    ];
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 600) {
          // Tablet/Desktop: NavigationRail
          return Scaffold(
            appBar: AppBar(
              title: const Text("GEM"),
            ),
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _onItemTapped,
                  labelType: NavigationRailLabelType.selected,
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.home),
                      label: Text('Home'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.search),
                      label: Text('Search'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.add_circle_outline),
                      label: Text('New'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.notifications),
                      label: Text('Notifications'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.person_outline),
                      label: Text('Profile'),
                    ),
                  ],
                ),
                Expanded(
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: _pages,
                  ),
                ),
              ],
            ),
          );
        } else {
          // Mobile: BottomNavigationBar
          return Scaffold(
            appBar: AppBar(
              title: const Text("GEM"),
            ),
            body: IndexedStack(
              index: _selectedIndex,
              children: _pages,
            ),
            bottomNavigationBar: BottomNavigationBar(
              currentIndex: _selectedIndex,
              onTap: _onItemTapped,
              backgroundColor: const Color(0xFFF8BBD0),
              selectedItemColor: Colors.black,
              unselectedItemColor: Colors.black54,
              type: BottomNavigationBarType.fixed,
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.home),
                  label: 'home',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.search),
                  label: 'search',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.add_circle_outline),
                  label: 'add',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.notifications),
                  label: 'notifications',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person_outline),
                  label: 'profile',
                ),
              ],
            ),
          );
        }
      },
    );
  }
}
import 'package:flutter/material.dart';
import '../../routes/app_routes.dart';
import '../../widgets/custom_bottom_bar.dart';
import './hotel_details_screen_initial_page.dart';

class HotelDetailsScreen extends StatefulWidget {
  const HotelDetailsScreen({super.key});

  @override
  HotelDetailsScreenState createState() => HotelDetailsScreenState();
}

class HotelDetailsScreenState extends State<HotelDetailsScreen> {
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  int currentIndex = 0;

  final List routes = [
    '/discover-screen',
    '/services-screen',
    '/orders-screen',
    '/profile-screen',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Navigator(
        key: navigatorKey,
        initialRoute: '/hotel-details-screen',
        onGenerateRoute: (settings) {
          switch (settings.name) {
            case '/hotel-details-screen' || '/':
              return MaterialPageRoute(
                builder: (context) => const HotelDetailsScreenInitialPage(),
                settings: settings,
              );
            default:
              if (AppRoutes.generateRoute(settings) != null) {
                return AppRoutes.generateRoute(settings);
              }
              return null;
          }
        },
      ),
      bottomNavigationBar: CustomBottomBar(
        currentIndex: currentIndex,
        onTap: (index) {
          if (AppRoutes.generateRoute(RouteSettings(name: routes[index])) == null) {
            return;
          }
          if (currentIndex != index) {
            setState(() => currentIndex = index);
            navigatorKey.currentState?.pushReplacementNamed(routes[index]);
          }
        },
      ),
    );
  }
}
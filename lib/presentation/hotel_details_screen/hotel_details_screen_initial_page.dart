import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../core/app_export.dart';
import './widgets/hotel_additional_info_widget.dart';
import './widgets/hotel_amenities_widget.dart';
import './widgets/hotel_image_carousel_widget.dart';
import './widgets/hotel_info_widget.dart';
import './widgets/service_cards_grid_widget.dart';

class HotelDetailsScreenInitialPage extends StatefulWidget {
  const HotelDetailsScreenInitialPage({super.key});

  @override
  State<HotelDetailsScreenInitialPage> createState() =>
      _HotelDetailsScreenInitialPageState();
}

class _HotelDetailsScreenInitialPageState
    extends State<HotelDetailsScreenInitialPage> {
  bool _isLoading = false;
  bool _isFavorite = false;

  final Map<String, dynamic> hotelData = {
    "id": "hotel_001",
    "name": "The Grand Meridian",
    "city": "New York",
    "address": "123 Fifth Avenue, Manhattan, New York, NY 10001",
    "rating": 4.9,
    "reviewCount": 2847,
    "description":
        "Experience unparalleled luxury at The Grand Meridian, where timeless elegance meets modern sophistication. Nestled in the heart of Manhattan, our hotel offers breathtaking city views, world-class dining, and personalized service that anticipates your every need.",
    "checkIn": "3:00 PM",
    "checkOut": "12:00 PM",
    "policies":
        "No smoking in rooms. Pets allowed with prior arrangement. Cancellation policy: 48 hours notice required.",
    "phone": "+1 (212) 555-0100",
    "email": "concierge@grandmeridian.com",
    "images": [
      {
        "url":
            "https://img.rocket.new/generatedImages/rocket_gen_img_15fd2e109-1772832142936.png",
        "semanticLabel":
            "Grand hotel exterior with classical architecture, marble columns, and elegant entrance at dusk",
      },
      {
        "url": "https://images.unsplash.com/photo-1665480893972-be6ea93d8779",
        "semanticLabel":
            "Luxurious hotel lobby with high ceilings, crystal chandeliers, and marble flooring",
      },
      {
        "url":
            "https://img.rocket.new/generatedImages/rocket_gen_img_15f0b933f-1772156372185.png",
        "semanticLabel":
            "Elegant hotel suite with king bed, white linens, and floor-to-ceiling city view windows",
      },
      {
        "url": "https://images.unsplash.com/photo-1711262116903-fc1b8220e64a",
        "semanticLabel":
            "Rooftop infinity pool overlooking city skyline at sunset with lounge chairs",
      },
    ],
    "amenities": [
      {"icon": "wifi", "label": "Free WiFi"},
      {"icon": "pool", "label": "Pool"},
      {"icon": "spa", "label": "Spa"},
      {"icon": "fitness_center", "label": "Gym"},
      {"icon": "restaurant", "label": "Restaurant"},
      {"icon": "local_parking", "label": "Parking"},
      {"icon": "room_service", "label": "Room Service"},
      {"icon": "local_bar", "label": "Bar"},
    ],
    "services": [
      {
        "id": "kitchen",
        "title": "Room Service",
        "description": "Gourmet dining delivered to your room",
        "icon": "room_service",
        "route": "/kitchen-service-screen",
        "available": true,
      },
      {
        "id": "laundry",
        "title": "Laundry",
        "description": "Express & standard laundry care",
        "icon": "local_laundry_service",
        "route": "/laundry-service-screen",
        "available": true,
      },
      {
        "id": "housekeeping",
        "title": "Housekeeping",
        "description": "Room cleaning & extra amenities",
        "icon": "cleaning_services",
        "route": "/room-keeping-screen",
        "available": true,
      },
      {
        "id": "restaurant",
        "title": "Restaurant",
        "description": "Fine dining & culinary experiences",
        "icon": "restaurant_menu",
        "route": "/restaurant-screen",
        "available": true,
      },
    ],
  };

  Future<void> _onRefresh() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 1));
    setState(() => _isLoading = false);
  }

  void _onServiceTap(Map<String, dynamic> service) {
    final route = service["route"] as String;
    Navigator.of(context, rootNavigator: true).pushNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        color: AppTheme.primaryDark,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 35.h,
              pinned: true,
              backgroundColor: AppTheme.backgroundDark,
              surfaceTintColor: Colors.transparent,
              leading: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  margin: EdgeInsets.all(1.5.w),
                  decoration: BoxDecoration(
                    color: AppTheme.cardDark.withValues(alpha: 0.9),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.borderDark, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: CustomIconWidget(
                    iconName: 'arrow_back_ios_new',
                    color: AppTheme.textHighEmphasisDark,
                    size: 18,
                  ),
                ),
              ),
              actions: [
                GestureDetector(
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('Share link copied!'),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: AppTheme.cardDark,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    );
                  },
                  child: Container(
                    margin: EdgeInsets.all(1.5.w),
                    padding: EdgeInsets.all(2.w),
                    decoration: BoxDecoration(
                      color: AppTheme.cardDark.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.borderDark, width: 1),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: CustomIconWidget(
                      iconName: 'share',
                      color: AppTheme.textHighEmphasisDark,
                      size: 18,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() => _isFavorite = !_isFavorite),
                  child: Container(
                    margin: EdgeInsets.only(
                      right: 4.w,
                      top: 1.5.w,
                      bottom: 1.5.w,
                      left: 1.w,
                    ),
                    padding: EdgeInsets.all(2.w),
                    decoration: BoxDecoration(
                      color: AppTheme.cardDark.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.borderDark, width: 1),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: CustomIconWidget(
                      iconName: _isFavorite ? 'favorite' : 'favorite_border',
                      color: _isFavorite
                          ? AppTheme.primaryDark
                          : AppTheme.textHighEmphasisDark,
                      size: 18,
                    ),
                  ),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: HotelImageCarouselWidget(
                  images: (hotelData["images"] as List)
                      .map((e) => e as Map<String, dynamic>)
                      .toList(),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 2.h, horizontal: 4.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      HotelInfoWidget(hotelData: hotelData),
                      SizedBox(height: 2.h),
                      HotelAmenitiesWidget(
                        amenities: (hotelData["amenities"] as List)
                            .map((e) => e as Map<String, dynamic>)
                            .toList(),
                      ),
                      SizedBox(height: 2.h),
                      ServiceCardsGridWidget(
                        services: (hotelData["services"] as List)
                            .map((e) => e as Map<String, dynamic>)
                            .toList(),
                        onServiceTap: _onServiceTap,
                      ),
                      SizedBox(height: 2.h),
                      HotelAdditionalInfoWidget(hotelData: hotelData),
                      SizedBox(height: 4.h),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

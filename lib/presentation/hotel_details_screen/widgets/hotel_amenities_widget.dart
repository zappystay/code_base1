import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

class HotelAmenitiesWidget extends StatelessWidget {
  final List<Map<String, dynamic>> amenities;

  const HotelAmenitiesWidget({super.key, required this.amenities});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Amenities',
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w700,
            color: AppTheme.textHighEmphasisDark,
          ),
        ),
        SizedBox(height: 1.2.h),
        SizedBox(
          height: 5.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: amenities.length,
            separatorBuilder: (_, __) => SizedBox(width: 2.w),
            itemBuilder: (context, index) {
              final amenity = amenities[index];
              return Container(
                padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.8.h),
                decoration: BoxDecoration(
                  color: AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.borderDark, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomIconWidget(
                      iconName: amenity["icon"] as String,
                      color: AppTheme.accentDark,
                      size: 16,
                    ),
                    SizedBox(width: 1.5.w),
                    Text(
                      amenity["label"] as String,
                      style: TextStyle(
                        color: AppTheme.textMediumEmphasisDark,
                        fontWeight: FontWeight.w500,
                        fontSize: 11.sp,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

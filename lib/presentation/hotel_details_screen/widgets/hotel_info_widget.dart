import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

class HotelInfoWidget extends StatelessWidget {
  final Map<String, dynamic> hotelData;

  const HotelInfoWidget({super.key, required this.hotelData});

  @override
  Widget build(BuildContext context) {
    final rating = hotelData["rating"] as double;
    final reviewCount = hotelData["reviewCount"] as int;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                hotelData["name"] as String,
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textHighEmphasisDark,
                  height: 1.2,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(width: 2.w),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.5.h),
              decoration: BoxDecoration(
                color: AppTheme.accentDark.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppTheme.accentDark.withValues(alpha: 0.4),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomIconWidget(
                    iconName: 'star',
                    color: AppTheme.accentDark,
                    size: 14,
                  ),
                  SizedBox(width: 1.w),
                  Text(
                    rating.toStringAsFixed(1),
                    style: TextStyle(
                      color: AppTheme.accentDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.sp,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 0.8.h),
        Row(
          children: [
            CustomIconWidget(
              iconName: 'location_on',
              color: AppTheme.accentDark,
              size: 16,
            ),
            SizedBox(width: 1.w),
            Expanded(
              child: Text(
                hotelData["address"] as String,
                style: TextStyle(
                  color: AppTheme.textMediumEmphasisDark,
                  fontSize: 11.sp,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        SizedBox(height: 0.5.h),
        Text(
          '$reviewCount reviews',
          style: TextStyle(
            color: AppTheme.textMediumEmphasisDark,
            fontSize: 11.sp,
          ),
        ),
        SizedBox(height: 1.5.h),
        Text(
          hotelData["description"] as String,
          style: TextStyle(
            color: AppTheme.textMediumEmphasisDark,
            fontSize: 12.sp,
            height: 1.6,
          ),
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

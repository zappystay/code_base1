import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

class HotelAdditionalInfoWidget extends StatelessWidget {
  final Map<String, dynamic> hotelData;

  const HotelAdditionalInfoWidget({super.key, required this.hotelData});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hotel Information',
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w700,
            color: AppTheme.textHighEmphasisDark,
          ),
        ),
        SizedBox(height: 1.5.h),
        _InfoCard(
          children: [
            _InfoRow(
              icon: 'login',
              label: 'Check-in',
              value: hotelData["checkIn"] as String,
            ),
            Divider(color: AppTheme.borderDark, height: 1),
            _InfoRow(
              icon: 'logout',
              label: 'Check-out',
              value: hotelData["checkOut"] as String,
            ),
          ],
        ),
        SizedBox(height: 1.5.h),
        Text(
          'Policies',
          style: TextStyle(
            fontSize: 13.sp,
            fontWeight: FontWeight.w600,
            color: AppTheme.textHighEmphasisDark,
          ),
        ),
        SizedBox(height: 0.8.h),
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(3.w),
          decoration: BoxDecoration(
            color: AppTheme.cardDark,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.borderDark, width: 1),
          ),
          child: Text(
            hotelData["policies"] as String,
            style: TextStyle(
              color: AppTheme.textMediumEmphasisDark,
              fontSize: 11.sp,
              height: 1.6,
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;

  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderDark, width: 1),
      ),
      child: Column(children: children),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.5.h),
      child: Row(
        children: [
          CustomIconWidget(
            iconName: icon,
            color: AppTheme.accentDark,
            size: 18,
          ),
          SizedBox(width: 3.w),
          Text(
            label,
            style: TextStyle(
              color: AppTheme.textMediumEmphasisDark,
              fontSize: 11.sp,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                color: AppTheme.textHighEmphasisDark,
                fontWeight: FontWeight.w600,
                fontSize: 11.sp,
              ),
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

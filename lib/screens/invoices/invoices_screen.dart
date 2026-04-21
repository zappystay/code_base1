import 'dart:convert';
import 'dart:io' if (dart.library.io) 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:universal_html/html.dart' as html;
import '../../core/constants/app_constants.dart';
import '../../models/invoice_model.dart';
import '../../repositories/order_repository.dart';
import '../../services/supabase_service.dart';
import '../../services/stay_session.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/skeleton_loader.dart';
import '../../theme/app_theme.dart';

// ignore_for_file: avoid_web_libraries_in_flutter

class _InvoiceWithStay {
  final Invoice invoice;
  final String hotelName;
  final String checkInDate;
  final String checkOutDate;
  final String stayStatus;

  _InvoiceWithStay({
    required this.invoice,
    required this.hotelName,
    required this.checkInDate,
    required this.checkOutDate,
    required this.stayStatus,
  });
}

class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  List<_InvoiceWithStay> _allInvoices = [];
  List<_InvoiceWithStay> _filteredInvoices = [];
  bool _isLoading = true;
  String? _error;

  // Filter state
  String _searchHotelName = '';
  DateTime? _filterCheckInFrom;
  DateTime? _filterCheckInTo;
  final TextEditingController _hotelSearchController = TextEditingController();
  late OrderRepository _repo;

  @override
  void initState() {
    super.initState();
    _repo = OrderRepository(SupabaseService.instance.client);
    _loadInvoices();
  }

  @override
  void dispose() {
    _hotelSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadInvoices() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      String userId = StaySession.instance.userId;
      if (userId.isEmpty) {
        final resolved = await StaySession.resolveUserId();
        if (resolved == null || resolved.isEmpty) {
          setState(() {
            _allInvoices = [];
            _filteredInvoices = [];
            _isLoading = false;
          });
          return;
        }
        userId = resolved;
      }

      // Step 1: Fetch all stays for this user (all statuses)
      final staysResponse = await SupabaseService.instance.client
          .from('stay')
          .select(
            'stay_id, check_in_date, check_out_date, status, hotel_property:hotel_id(name, city)',
          )
          .eq('main_user_id', userId)
          .order('check_in_date', ascending: false);

      final stays = List<Map<String, dynamic>>.from(staysResponse as List);
      if (stays.isEmpty) {
        if (mounted) {
          setState(() {
            _allInvoices = [];
            _filteredInvoices = [];
            _isLoading = false;
          });
        }
        return;
      }

      final stayIds = stays.map((s) => s['stay_id'] as String).toList();

      // Build a map of stayId -> stay info
      final Map<String, Map<String, dynamic>> stayMap = {
        for (final s in stays) s['stay_id'] as String: s,
      };

      // Step 2: Fetch all invoices for all those stay_ids
      final invoicesResponse = await SupabaseService.instance.client
          .from('invoices')
          .select('*, service_orders(status, serv_id)')
          .inFilter('stay_id', stayIds)
          .order('created_at', ascending: false);

      final rawInvoices = List<Map<String, dynamic>>.from(
        invoicesResponse as List,
      );
      final invoicesWithStay = rawInvoices.map((json) {
        final invoice = Invoice.fromJson(json);
        final stayInfo = stayMap[invoice.stayId];
        final hotel = stayInfo?['hotel_property'] as Map<String, dynamic>?;
        final hotelName = hotel?['name'] as String? ?? 'Hotel';
        final city = hotel?['city'] as String? ?? '';
        final displayHotel = city.isNotEmpty ? '$hotelName, $city' : hotelName;
        return _InvoiceWithStay(
          invoice: invoice,
          hotelName: displayHotel,
          checkInDate: stayInfo?['check_in_date'] as String? ?? '',
          checkOutDate: stayInfo?['check_out_date'] as String? ?? '',
          stayStatus: stayInfo?['status'] as String? ?? '',
        );
      }).toList();

      if (mounted) {
        setState(() {
          _allInvoices = invoicesWithStay;
          _filteredInvoices = invoicesWithStay;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredInvoices = _allInvoices.where((item) {
        // Hotel name filter
        if (_searchHotelName.isNotEmpty) {
          if (!item.hotelName.toLowerCase().contains(
            _searchHotelName.toLowerCase(),
          )) {
            return false;
          }
        }
        // Check-in date from filter
        if (_filterCheckInFrom != null && item.checkInDate.isNotEmpty) {
          final checkIn = DateTime.tryParse(item.checkInDate);
          if (checkIn != null && checkIn.isBefore(_filterCheckInFrom!)) {
            return false;
          }
        }
        // Check-in date to filter
        if (_filterCheckInTo != null && item.checkInDate.isNotEmpty) {
          final checkIn = DateTime.tryParse(item.checkInDate);
          if (checkIn != null && checkIn.isAfter(_filterCheckInTo!)) {
            return false;
          }
        }
        return true;
      }).toList();
    });
  }

  void _clearFilters() {
    _hotelSearchController.clear();
    setState(() {
      _searchHotelName = '';
      _filterCheckInFrom = null;
      _filterCheckInTo = null;
      _filteredInvoices = List.from(_allInvoices);
    });
  }

  bool get _hasActiveFilters =>
      _searchHotelName.isNotEmpty ||
      _filterCheckInFrom != null ||
      _filterCheckInTo != null;

  Future<void> _pickDateFrom() async {
    final picked = await showDatePicker(
      context: context,
      initialDate:
          _filterCheckInFrom ??
          DateTime.now().subtract(const Duration(days: 30)),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppConstants.primaryColor,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _filterCheckInFrom = picked);
      _applyFilters();
    }
  }

  Future<void> _pickDateTo() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _filterCheckInTo ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppConstants.primaryColor,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _filterCheckInTo = picked);
      _applyFilters();
    }
  }

  Future<void> _downloadInvoice(_InvoiceWithStay item) async {
    try {
      final invoice = item.invoice;
      final content = _buildInvoiceCsvContent(item);
      final fileName = '${invoice.shortId}.csv';

      if (kIsWeb) {
        final bytes = utf8.encode(content);
        final blob = html.Blob([bytes]);
        final url = html.Url.createObjectUrlFromBlob(blob);
        final anchor = html.AnchorElement(href: url)
          ..setAttribute('download', fileName)
          ..click();
        html.Url.revokeObjectUrl(url);
      } else {
        final directory = await getApplicationDocumentsDirectory();
        final file = File('${directory.path}/$fileName');
        await file.writeAsString(content);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Invoice saved to: ${file.path}',
                style: GoogleFonts.inter(color: Colors.white),
              ),
              backgroundColor: AppConstants.successColor,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to download invoice',
              style: GoogleFonts.inter(color: Colors.white),
            ),
            backgroundColor: AppConstants.errorColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    }
  }

  String _buildInvoiceCsvContent(_InvoiceWithStay item) {
    final invoice = item.invoice;
    final lines = [
      'Invoice ID,Hotel,Check-In,Check-Out,Order Ref,Total Amount,Payment Status,Payment Method,Date',
      '"${invoice.invoiceId}","${item.hotelName}","${item.checkInDate}","${item.checkOutDate}","${invoice.soId ?? ''}","${invoice.totalAmount?.toStringAsFixed(2) ?? '0.00'}","${invoice.paymentStatus ?? ''}","${invoice.paymentMethod ?? ''}","${invoice.createdAt != null ? _formatDate(invoice.createdAt!) : ''}"',
    ];
    return lines.join('\n');
  }

  double get _totalPaid => _filteredInvoices
      .where((i) => i.invoice.isPaid)
      .fold(0, (sum, i) => sum + (i.invoice.totalAmount ?? 0));

  double get _totalPending => _filteredInvoices
      .where((i) => !i.invoice.isPaid)
      .fold(0, (sum, i) => sum + (i.invoice.totalAmount ?? 0));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundDark,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.cardDark,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.borderDark),
            ),
            child: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 16,
              color: Colors.white,
            ),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Invoices',
          style: GoogleFonts.dmSans(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          if (_hasActiveFilters)
            TextButton.icon(
              onPressed: _clearFilters,
              icon: const Icon(
                Icons.clear,
                size: 16,
                color: AppTheme.primaryDark,
              ),
              label: Text(
                'Clear',
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  color: AppTheme.primaryDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFilterSection(),
            if (!_isLoading && _filteredInvoices.isNotEmpty)
              _buildSummaryCards(),
            Expanded(child: _buildContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterSection() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        border: Border(bottom: BorderSide(color: AppTheme.borderDark)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hotel name search
          TextField(
            controller: _hotelSearchController,
            onChanged: (val) {
              _searchHotelName = val;
              _applyFilters();
            },
            style: GoogleFonts.dmSans(fontSize: 14, color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Search by hotel name...',
              hintStyle: GoogleFonts.dmSans(
                fontSize: 14,
                color: AppTheme.textMediumEmphasisDark,
              ),
              prefixIcon: const Icon(
                Icons.search,
                size: 20,
                color: AppTheme.textMediumEmphasisDark,
              ),
              suffixIcon: _searchHotelName.isNotEmpty
                  ? IconButton(
                      icon: const Icon(
                        Icons.close,
                        size: 18,
                        color: AppTheme.textMediumEmphasisDark,
                      ),
                      onPressed: () {
                        _hotelSearchController.clear();
                        _searchHotelName = '';
                        _applyFilters();
                      },
                    )
                  : null,
              filled: true,
              fillColor: AppTheme.elevatedDark,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppTheme.borderDark),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppTheme.borderDark),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppTheme.primaryDark),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Date range filters
          Row(
            children: [
              Expanded(
                child: _DateFilterChip(
                  label: _filterCheckInFrom != null
                      ? 'From: ${_shortDate(_filterCheckInFrom!)}'
                      : 'Check-in From',
                  isActive: _filterCheckInFrom != null,
                  onTap: _pickDateFrom,
                  onClear: _filterCheckInFrom != null
                      ? () {
                          setState(() => _filterCheckInFrom = null);
                          _applyFilters();
                        }
                      : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DateFilterChip(
                  label: _filterCheckInTo != null
                      ? 'To: ${_shortDate(_filterCheckInTo!)}'
                      : 'Check-in To',
                  isActive: _filterCheckInTo != null,
                  onTap: _pickDateTo,
                  onClear: _filterCheckInTo != null
                      ? () {
                          setState(() => _filterCheckInTo = null);
                          _applyFilters();
                        }
                      : null,
                ),
              ),
            ],
          ),
          if (_hasActiveFilters) ...[
            const SizedBox(height: 6),
            Text(
              '${_filteredInvoices.length} of ${_allInvoices.length} invoices',
              style: GoogleFonts.dmSans(
                fontSize: 12,
                color: AppTheme.primaryDark,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryCards() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: _SummaryCard(
              label: 'Paid',
              amount: _totalPaid,
              color: const Color(0xFF4ADE80),
              bgColor: const Color(0xFF0D2B1A),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _SummaryCard(
              label: 'Pending',
              amount: _totalPending,
              color: const Color(0xFFE5A00D),
              bgColor: const Color(0xFF2A1F05),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          children: [
            const SizedBox(height: 24),
            const ZappyLoadingScreen(message: 'Loading invoices...'),
            const SizedBox(height: 32),
            const InvoiceCardSkeleton(),
            const InvoiceCardSkeleton(),
            const InvoiceCardSkeleton(),
          ],
        ),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppTheme.primaryDark.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.wifi_off,
                  size: 32,
                  color: AppTheme.primaryDark,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Unable to load invoices',
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _loadInvoices,
                child: Text(
                  'Retry',
                  style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (_allInvoices.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.primaryDark.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.receipt_outlined,
                size: 36,
                color: AppTheme.primaryDark,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No invoices yet',
              style: GoogleFonts.dmSans(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your billing history will appear here',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                color: AppTheme.textMediumEmphasisDark,
              ),
            ),
          ],
        ),
      );
    }
    if (_filteredInvoices.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.filter_list_off,
              size: 48,
              color: AppTheme.textMediumEmphasisDark,
            ),
            const SizedBox(height: 16),
            Text(
              'No invoices match your filters',
              style: GoogleFonts.dmSans(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _clearFilters,
              child: Text(
                'Clear Filters',
                style: GoogleFonts.dmSans(
                  color: AppTheme.primaryDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadInvoices,
      color: AppTheme.primaryDark,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        itemCount: _filteredInvoices.length,
        itemBuilder: (context, index) => _InvoiceCard(
          item: _filteredInvoices[index],
          onDownload: () => _downloadInvoice(_filteredInvoices[index]),
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year} at ${dt.hour.toString().padLeft(2, "0")}:${dt.minute.toString().padLeft(2, "0")}';
  }

  String _shortDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }
}

class _DateFilterChip extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _DateFilterChip({
    required this.label,
    required this.isActive,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? AppTheme.primaryDark.withValues(alpha: 0.15)
              : AppTheme.elevatedDark,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isActive ? AppTheme.primaryDark : AppTheme.borderDark,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 14,
              color: isActive
                  ? AppTheme.primaryDark
                  : AppTheme.textMediumEmphasisDark,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  color: isActive
                      ? AppTheme.primaryDark
                      : AppTheme.textMediumEmphasisDark,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (onClear != null)
              GestureDetector(
                onTap: onClear,
                child: const Icon(
                  Icons.close,
                  size: 14,
                  color: AppTheme.primaryDark,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;
  final Color bgColor;

  const _SummaryCard({
    required this.label,
    required this.amount,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppConstants.radiusLG),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.dmSans(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '₹${amount.toStringAsFixed(0)}',
            style: GoogleFonts.dmSans(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  final _InvoiceWithStay item;
  final VoidCallback onDownload;

  const _InvoiceCard({required this.item, required this.onDownload});

  @override
  Widget build(BuildContext context) {
    final invoice = item.invoice;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(AppConstants.radiusLG),
        border: Border.all(color: AppTheme.borderDark),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hotel name + status badge
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.accentDark.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.hotel_outlined,
                  color: AppTheme.accentDark,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.hotelName,
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (item.checkInDate.isNotEmpty)
                      Text(
                        '${_fmtDate(item.checkInDate)} → ${_fmtDate(item.checkOutDate)}',
                        style: GoogleFonts.dmSans(
                          fontSize: 11,
                          color: AppTheme.textMediumEmphasisDark,
                        ),
                      ),
                  ],
                ),
              ),
              StatusBadge(
                status: invoice.paymentStatus ?? 'pending',
                isPayment: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: AppTheme.borderDark),
          const SizedBox(height: 12),
          // Invoice ID + amount
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    invoice.shortId,
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Order: ${invoice.shortOrderRef}',
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      color: AppTheme.textMediumEmphasisDark,
                    ),
                  ),
                ],
              ),
              Text(
                '₹${invoice.totalAmount?.toStringAsFixed(2) ?? "0.00"}',
                style: GoogleFonts.dmSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          if (invoice.createdAt != null) ...[
            const SizedBox(height: 6),
            Text(
              _formatDateTime(invoice.createdAt!),
              style: GoogleFonts.dmSans(
                fontSize: 11,
                color: AppTheme.textMediumEmphasisDark,
              ),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onDownload,
              icon: const Icon(Icons.download_outlined, size: 16),
              label: Text(
                'Download Invoice',
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primaryDark,
                side: const BorderSide(color: AppTheme.primaryDark),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusMD),
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _fmtDate(String raw) {
    if (raw.isEmpty) return '--';
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year} at ${dt.hour.toString().padLeft(2, "0")}:${dt.minute.toString().padLeft(2, "0")}';
  }
}

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import '../../app/theme/ant_design_theme.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/employee_model.dart';
import '../../providers/employee_provider.dart';

class ExpenseScreen extends StatefulWidget {
  final EmployeeProvider provider;

  const ExpenseScreen({
    super.key,
    required this.provider,
  });

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  final List<String> _filters = ['All', 'Pending', 'Approved', 'Rejected'];

  void _showExpenseRequestModal(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ExpenseRequestFormModal(
        onAddClaim: (claim) async {
          final error = await widget.provider.submitExpenseClaimToBackend(
            claim: claim,
          );
          if (!mounted) return;
          if (error == null) {
            messenger.showSnackBar(
              const SnackBar(
                content: Text('Expense request submitted successfully!'),
                backgroundColor: Color(0xFF2563EB),
                behavior: SnackBarBehavior.floating,
              ),
            );
          } else {
            messenger.showSnackBar(
              SnackBar(
                content: Text(error),
                backgroundColor: const Color(0xFFDC2626),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Bill Proof Preview Dialog (Exact from Image 3)
  // ---------------------------------------------------------------------------
  void _showBillProofDialog(ClaimModel claim) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fileName = claim.receiptFileName ?? 'samurai-dark-night-minimal-4k-9t-1366x768.jpg';
    final hasLocalFile = claim.receiptFilePath != null && File(claim.receiptFilePath!).existsSync();
    final hasRemoteUrl = claim.receiptFileUrl != null && claim.receiptFileUrl!.isNotEmpty;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
        insetPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 20.h),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(16.r),
          ),
          padding: EdgeInsets.all(16.r),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Title Row: Bill Proof — Category (Amount) + Close 'X'
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Bill Proof — ${claim.category} (${claim.amount})',
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                    SizedBox(width: 8.w),
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: Icon(Icons.close, color: Colors.grey, size: 20.sp),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),

                // Outer Card Border matching Image 3
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      // Top Info Row: [Submitted Bill Proof] filename + [Download]
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.vertical(top: Radius.circular(10.r)),
                          border: Border(
                            bottom: BorderSide(
                              color: isDark ? const Color(0xFF475569) : const Color(0xFFE2E8F0),
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(6.r),
                              ),
                              child: Text(
                                'Submitted Bill Proof',
                                style: TextStyle(
                                  fontSize: 10.5.sp,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF2563EB),
                                ),
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: Text(
                                fileName,
                                style: TextStyle(
                                  fontSize: 11.5.sp,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white : const Color(0xFF334155),
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                            SizedBox(width: 8.w),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                                side: const BorderSide(color: Color(0xFFCBD5E1)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6.r)),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Downloading $fileName...')),
                                );
                              },
                              icon: Icon(Icons.download_rounded, size: 14.sp, color: const Color(0xFF334155)),
                              label: Text(
                                'Download',
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF334155),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Bill Proof Image Preview
                      Container(
                        height: 270.h.clamp(190.0, 320.0),
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.vertical(bottom: Radius.circular(10.r)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: hasLocalFile
                            ? InteractiveViewer(
                                child: Image.file(
                                  File(claim.receiptFilePath!),
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) => _buildSamuraiFallbackProof(),
                                ),
                              )
                            : (hasRemoteUrl
                                  ? InteractiveViewer(
                                      child: Image.network(
                                        claim.receiptFileUrl!,
                                        fit: BoxFit.contain,
                                        errorBuilder: (context, error, stackTrace) => _buildSamuraiFallbackProof(),
                                      ),
                                    )
                                  : _buildSamuraiFallbackProof()),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 14.h),

                // Close Button on Bottom Right
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.h),
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
                    ),
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(
                      'Close',
                      style: TextStyle(
                        color: const Color(0xFF334155),
                        fontWeight: FontWeight.w600,
                        fontSize: 13.sp,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSamuraiFallbackProof() {
    return const CustomPaint(
      size: Size.infinite,
      painter: _SamuraiMoonPainter(),
    );
  }

  void _showPaymentProofDialog(ClaimModel claim) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
        title: Row(
          children: [
            Icon(Icons.check_circle, color: AppColors.completedGreen, size: 22.sp),
            SizedBox(width: 8.w),
            Expanded(
              child: Text(
                'Payment Settlement Proof',
                style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ],
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.all(14.r),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            claim.paymentMethod ?? 'Paid via UPI',
                            style: TextStyle(
                              color: AppColors.completedGreen,
                              fontWeight: FontWeight.bold,
                              fontSize: 14.sp,
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          claim.paymentDate ?? claim.date,
                          style: TextStyle(
                            color: AppColors.completedGreen,
                            fontSize: 12.sp,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      'Ref / Txn ID: ${claim.txnId ?? 'UPI-9823419082'}',
                      style: TextStyle(
                        color: const Color(0xFF065F46),
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Divider(height: 16.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Settled Amount:', style: TextStyle(fontSize: 13.sp)),
                        Text(
                          claim.amount,
                          style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.completedGreen,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Done', style: TextStyle(fontSize: 13.sp)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeFilter = widget.provider.claimsFilter;
    final claims = widget.provider.filteredClaims;

    final totalCount = widget.provider.totalClaimsCount;
    final pendingCount = widget.provider.pendingClaimsCount;
    final approvedCount = widget.provider.approvedClaimsCount;

    final totalAmount = widget.provider.totalClaimedAmount;
    final pendingAmount = widget.provider.pendingClaimedAmount;
    final approvedAmount = widget.provider.approvedClaimedAmount;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 18.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Title & Subtitle + "+ Expense Request" Button
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Expense & Claims',
                      style: AppTextStyles.screenTitle.copyWith(
                        color: isDark ? Colors.white : AppColors.textPrimary,
                        fontSize: 22.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      'Submit and track field conveyance, fuel and inspection claims',
                      style: TextStyle(
                        fontSize: 12.5.sp,
                        color: isDark ? Colors.grey[400] : const Color(0xFF6B7280),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
                ),
                onPressed: () => _showExpenseRequestModal(context),
                icon: Icon(Icons.add, size: 17.sp),
                label: Text(
                  'Expense Request',
                  style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          SizedBox(height: 18.h),

          // 3 Metric Summary Cards Row
          Row(
            children: [
              // Total Claimed Card
              Expanded(
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 12.h),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: isDark ? const Color.fromRGBO(255, 255, 255, 0.08) : const Color(0xFFEDF2F7),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color.fromRGBO(0, 0, 0, 0.02),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Claimed',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w500,
                          color: isDark ? Colors.grey[400] : const Color(0xFF6B7280),
                        ),
                      ),
                      SizedBox(height: 4.h),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '₹ ${totalAmount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}',
                          style: TextStyle(
                            fontSize: 17.sp,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        '$totalCount requests',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: isDark ? Colors.grey[500] : const Color(0xFF9CA3AF),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 8.w),

              // Pending Card (Soft Amber Tint)
              Expanded(
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 12.h),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF2E2415) : const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: isDark ? const Color(0xFF78350F) : const Color(0xFFFEF3C7),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pending',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFD97706),
                        ),
                      ),
                      SizedBox(height: 4.h),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '₹ ${pendingAmount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}',
                          style: TextStyle(
                            fontSize: 17.sp,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFFD97706),
                          ),
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        '$pendingCount pending',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: const Color(0xFFB45309),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 8.w),

              // Approved Card (Soft Green Tint)
              Expanded(
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 12.h),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF132D20) : const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: isDark ? const Color(0xFF065F46) : const Color(0xFFD1FAE5),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Approved',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF16A34A),
                        ),
                      ),
                      SizedBox(height: 4.h),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '₹ ${approvedAmount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}',
                          style: TextStyle(
                            fontSize: 17.sp,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF16A34A),
                          ),
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        '$approvedCount settled',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: const Color(0xFF15803D),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 18.h),

          // Filter Tabs Pills
          SizedBox(
            height: 38.h.clamp(34.0, 46.0),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              separatorBuilder: (_, _) => SizedBox(width: 8.w),
              itemBuilder: (context, index) {
                final filter = _filters[index];
                final isSelected = activeFilter.toLowerCase() == filter.toLowerCase();

                String label = filter;
                if (filter == 'All') {
                  label = 'All ($totalCount)';
                } else if (filter == 'Pending') {
                  label = 'Pending ($pendingCount)';
                } else if (filter == 'Approved') {
                  label = 'Approved ($approvedCount)';
                }

                return GestureDetector(
                  onTap: () => widget.provider.setClaimsFilter(filter),
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? (isDark ? AppColors.darkCard : Colors.white)
                          : (isDark ? Colors.grey[850] : Colors.transparent),
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(
                        color: isSelected
                            ? (isDark ? AppColors.accent : const Color(0xFFD1D5DB))
                            : Colors.transparent,
                        width: 1.2,
                      ),
                      boxShadow: isSelected && !isDark
                          ? const [
                              BoxShadow(
                                color: Color.fromRGBO(0, 0, 0, 0.04),
                                blurRadius: 4,
                                offset: Offset(0, 1),
                              )
                            ]
                          : [],
                    ),
                    child: Center(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? (isDark ? Colors.white : AppColors.textPrimary)
                              : (isDark ? Colors.grey[400] : AppColors.textMuted),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SizedBox(height: 18.h),

          // Claims Card List
          if (claims.isEmpty)
            Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40.h),
                child: Text(
                  'No claims found for "$activeFilter"',
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: isDark ? Colors.grey[400] : AppColors.textMuted,
                  ),
                ),
              ),
            )
          else
            ...claims.map((claim) {
              final isApproved = claim.status.toLowerCase().contains('approved');

              return Container(
                margin: EdgeInsets.only(bottom: 16.h),
                padding: EdgeInsets.all(16.r),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(
                    color: isDark ? const Color.fromRGBO(255, 255, 255, 0.08) : const Color(0xFFEDF2F7),
                    width: 1.0,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color.fromRGBO(0, 0, 0, 0.02),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Row 1: Category Pill & Status Badge (full-width Wrap preserves space-between alignment)
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        spacing: 8.w,
                        runSpacing: 6.h,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          // Category Pill with AntTag
                          AntTag.processing(text: claim.category),

                          // Status Badge with AntTag
                          if (isApproved)
                            AntTag.success(
                              text: 'Approved',
                              icon: Icons.check_circle_outline_rounded,
                            )
                          else if (claim.status == 'Rejected')
                            AntTag.error(
                              text: 'Rejected',
                              icon: Icons.close_rounded,
                            )
                          else
                            AntTag.warning(
                              text: 'Pending Approval',
                              icon: Icons.access_time_rounded,
                            ),
                        ],
                      ),
                    ),
                    SizedBox(height: 12.h),

                    // Row 2: Amount & Date
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            claim.amount,
                            style: TextStyle(
                              fontSize: 22.sp,
                              fontWeight: FontWeight.w800,
                              color: isDark ? Colors.white : AppColors.textPrimary,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 14.sp,
                              color: isDark ? Colors.grey[400] : const Color(0xFF9CA3AF),
                            ),
                            SizedBox(width: 5.w),
                            Text(
                              claim.date,
                              style: TextStyle(
                                fontSize: 13.sp,
                                color: isDark ? Colors.grey[400] : const Color(0xFF6B7280),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: 10.h),

                    // Row 3: Description in Light Gray Container
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color.fromRGBO(255, 255, 255, 0.04)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Text(
                        claim.title,
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: isDark ? Colors.grey[300] : const Color(0xFF334155),
                          height: 1.35,
                        ),
                      ),
                    ),
                    SizedBox(height: 12.h),

                    // Row 4: Action Buttons / Receipt Subtext (Wrap prevents overflow on narrow screens)
                    if (claim.hasReceiptProof) ...[
                      Wrap(
                        spacing: 8.w,
                        runSpacing: 8.h,
                        children: [
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
                              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                            ),
                            onPressed: () => _showBillProofDialog(claim),
                            icon: Icon(Icons.attach_file, size: 16.sp, color: const Color(0xFF475569)),
                            label: Text(
                              'View Bill Proof',
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF334155),
                              ),
                            ),
                          ),
                          if (claim.hasPaymentProof)
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Color(0xFF16A34A)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
                                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                              ),
                              onPressed: () => _showPaymentProofDialog(claim),
                              icon: Icon(Icons.visibility_outlined, size: 16.sp, color: const Color(0xFF16A34A)),
                              label: Text(
                                'View Payment Proof',
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF16A34A),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ] else ...[
                      Text(
                        'No receipt attached',
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: const Color(0xFF94A3B8),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],

                    // Row 5: Settlement Box (for Approved claims)
                    if (isApproved && claim.hasPaymentProof) ...[
                      SizedBox(height: 10.h),
                      Container(
                        padding: EdgeInsets.all(12.r),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF132D20) : const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(8.r),
                          border: Border.all(
                            color: isDark ? const Color(0xFF065F46) : const Color(0xFFA7F3D0),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    claim.paymentMethod ?? 'Paid via UPI',
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF15803D),
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Text(
                                  claim.paymentDate ?? claim.date,
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    color: const Color(0xFF15803D),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              'Ref / Txn ID: ${claim.txnId ?? 'UPI-9823419082'}',
                              style: TextStyle(
                                fontSize: 11.sp,
                                color: const Color(0xFF166534),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

// ----------------------------------------------------
// EXPENSE REQUEST FORM MODAL (Matching Image 1)
// ----------------------------------------------------
class _ExpenseRequestFormModal extends StatefulWidget {
  final Function(ClaimModel) onAddClaim;

  const _ExpenseRequestFormModal({required this.onAddClaim});

  @override
  State<_ExpenseRequestFormModal> createState() => _ExpenseRequestFormModalState();
}

class _ExpenseRequestFormModalState extends State<_ExpenseRequestFormModal> {
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  String _expenseType = 'Travel / Fuel';
  DateTime _expenseDate = DateTime(2026, 11, 24);
  String? _attachedFileName;
  String? _attachedFilePath;
  String? _attachedFileSize;

  final List<String> _expenseTypes = [
    'Travel / Fuel',
    'Food / Refreshments',
    'Accommodation',
    'Stationery / Printing',
    'Site Equipment',
    'Other',
  ];

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expenseDate,
      firstDate: DateTime(2025, 1, 1),
      lastDate: DateTime(2027, 12, 31),
    );
    if (picked != null) {
      setState(() => _expenseDate = picked);
    }
  }

  void _pickProofImage() {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Attach Bill Proof',
                style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12.h),
              ListTile(
                leading: Container(
                  padding: EdgeInsets.all(8.r),
                  decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(8.r)),
                  child: Icon(Icons.camera_alt_outlined, color: const Color(0xFF2563EB), size: 22.sp),
                ),
                title: Text('Take Photo with Camera', style: TextStyle(fontSize: 14.sp)),
                subtitle: Text('Capture receipt, bill or fuel voucher', style: TextStyle(fontSize: 11.sp)),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _captureProof(ImageSource.camera);
                },
              ),
              ListTile(
                leading: Container(
                  padding: EdgeInsets.all(8.r),
                  decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(8.r)),
                  child: Icon(Icons.photo_library_outlined, color: const Color(0xFF2563EB), size: 22.sp),
                ),
                title: Text('Choose from Device Gallery', style: TextStyle(fontSize: 14.sp)),
                subtitle: Text('Select receipt image from photo library', style: TextStyle(fontSize: 11.sp)),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _captureProof(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: Container(
                  padding: EdgeInsets.all(8.r),
                  decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(8.r)),
                  child: Icon(Icons.receipt_long_outlined, color: const Color(0xFF2563EB), size: 22.sp),
                ),
                title: Text('Use Sample samurai-dark-night Proof', style: TextStyle(fontSize: 14.sp)),
                subtitle: Text('Attach samurai-dark-night-minimal-4k-9t-1366x768.jpg (173.6 KB)', style: TextStyle(fontSize: 11.sp)),
                onTap: () {
                  Navigator.of(ctx).pop();
                  setState(() {
                    _attachedFileName = 'samurai-dark-night-minimal-4k-9t-1366x768.jpg';
                    _attachedFileSize = '173.6 KB';
                    _attachedFilePath = null;
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _captureProof(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(source: source, imageQuality: 85);
      if (file != null) {
        final f = File(file.path);
        final bytes = await f.length();
        final kb = (bytes / 1024).toStringAsFixed(1);
        setState(() {
          _attachedFilePath = file.path;
          _attachedFileName = file.name;
          _attachedFileSize = '$kb KB';
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error selecting proof: $e')),
        );
      }
    }
  }

  void _submit() {
    final amountText = _amountController.text.trim();
    final descText = _descriptionController.text.trim();

    if (amountText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter the expense amount')),
      );
      return;
    }

    if (descText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a description')),
      );
      return;
    }

    final double amountVal = double.tryParse(amountText.replaceAll('₹', '').replaceAll(',', '').trim()) ?? 0.0;

    final newClaim = ClaimModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      claimNo: 'CLM/2026/00${DateTime.now().millisecond}',
      title: descText,
      category: _expenseType,
      amount: '₹ ${amountVal.toInt()}',
      amountValue: amountVal,
      date: DateFormatter.format(_expenseDate),
      status: 'Pending Approval',
      hasReceiptProof: _attachedFileName != null,
      receiptFileName: _attachedFileName,
      receiptFilePath: _attachedFilePath,
      receiptFileSize: _attachedFileSize,
      employeeName: 'Ravi Shankar',
    );

    widget.onAddClaim(newClaim);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      constraints: BoxConstraints(maxHeight: 0.92.sh),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      padding: EdgeInsets.only(
        top: 18.h,
        left: 20.w,
        right: 20.w,
        bottom: MediaQuery.of(context).viewInsets.bottom + MediaQuery.of(context).padding.bottom + 20.h,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Modal Header: Paperclip Icon + "Expense Request" + "X"
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.attach_file_rounded,
                        color: const Color(0xFF2563EB),
                        size: 22.sp,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          'Expense Request',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.white : const Color(0xFF111827),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, color: Colors.grey, size: 22.sp),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            Divider(height: 20.h),

            // Field 1: Type of Expense (Dropdown)
            Text(
              'Type of Expense',
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.grey[300] : const Color(0xFF374151),
              ),
            ),
            SizedBox(height: 6.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 14.w),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF334155) : Colors.white,
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _expenseType,
                  isExpanded: true,
                  borderRadius: BorderRadius.circular(12.r),
                  menuMaxHeight: 320.h,
                  elevation: 8,
                  icon: Icon(Icons.keyboard_arrow_down, color: Colors.grey, size: 22.sp),
                  dropdownColor: isDark ? const Color(0xFF334155) : Colors.white,
                  items: _expenseTypes.map((type) {
                    return DropdownMenuItem(
                      value: type,
                      child: Text(
                        type,
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: isDark ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _expenseType = val);
                  },
                ),
              ),
            ),
            SizedBox(height: 16.h),

            // Field 2: * Amount (₹)
            _buildFieldLabel('Amount (₹)', isDark: isDark),
            SizedBox(height: 6.h),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              style: TextStyle(
                fontSize: 14.sp,
                color: isDark ? Colors.white : AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: '₹ e.g. 8,845',
                hintStyle: TextStyle(color: const Color(0xFF94A3B8), fontSize: 14.sp),
                filled: true,
                fillColor: isDark ? const Color(0xFF334155) : Colors.white,
                contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.r),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.r),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
              ),
            ),
            SizedBox(height: 16.h),

            // Field 3: * 📅 Expense Date
            _buildFieldLabel('Expense Date', hasCalendarIcon: true, isDark: isDark),
            SizedBox(height: 6.h),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(10.r),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF334155) : Colors.white,
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      DateFormatter.format(_expenseDate),
                      style: TextStyle(
                        fontSize: 14.sp,
                        color: isDark ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 18.sp,
                      color: const Color(0xFF2563EB),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16.h),

            // Field 4: Attach Proof (Document / Image) (Exact from Image 1)
            Text(
              'Attach Proof (Document / Image)',
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.grey[300] : const Color(0xFF374151),
              ),
            ),
            SizedBox(height: 6.h),
            if (_attachedFileName != null)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF334155) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.attach_file_rounded, color: const Color(0xFF2563EB), size: 20.sp),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _attachedFileName!,
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white : const Color(0xFF1E293B),
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            _attachedFileSize ?? '173.6 KB',
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: isDark ? Colors.grey[400] : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: Icon(Icons.cancel_outlined, color: const Color(0xFFEF4444), size: 20.sp),
                      onPressed: () {
                        setState(() {
                          _attachedFileName = null;
                          _attachedFilePath = null;
                          _attachedFileSize = null;
                        });
                      },
                    ),
                  ],
                ),
              )
            else
              InkWell(
                onTap: _pickProofImage,
                borderRadius: BorderRadius.circular(10.r),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(vertical: 20.h, horizontal: 16.w),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(
                      color: const Color(0xFFCBD5E1),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.cloud_upload_outlined, color: const Color(0xFF2563EB), size: 30.sp),
                      SizedBox(height: 6.h),
                      Text(
                        'Click to attach receipt or proof image',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : const Color(0xFF1E293B),
                        ),
                      ),
                      SizedBox(height: 3.h),
                      Text(
                        'Take photo with camera or choose from gallery',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11.sp, color: const Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
              ),
            SizedBox(height: 4.h),
            Text(
              'Upload receipt, bill, fuel voucher, or payment ticket (Max 10MB)',
              style: TextStyle(fontSize: 11.sp, color: isDark ? Colors.grey[400] : const Color(0xFF94A3B8)),
            ),
            SizedBox(height: 16.h),

            // Field 5: * Description with character counter
            _buildFieldLabel('Description', isDark: isDark),
            SizedBox(height: 6.h),
            TextField(
              controller: _descriptionController,
              maxLines: 3,
              maxLength: 500,
              onChanged: (_) => setState(() {}),
              style: TextStyle(
                fontSize: 14.sp,
                color: isDark ? Colors.white : AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Enter purpose of expense (e.g., Fuel conveyance for Tiruppur site inspection)...',
                hintStyle: TextStyle(color: const Color(0xFF94A3B8), fontSize: 13.sp),
                filled: true,
                fillColor: isDark ? const Color(0xFF334155) : Colors.white,
                contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                counterText: '${_descriptionController.text.length} / 500',
                counterStyle: TextStyle(
                  fontSize: 11.sp,
                  color: isDark ? Colors.grey[400] : const Color(0xFF64748B),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.r),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.r),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
              ),
            ),
            SizedBox(height: 20.h),

            // Action Buttons: Cancel and Request (Exact from Image 1)
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 11.h),
                    side: const BorderSide(color: Color(0xFFD1D5DB)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
                  ),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      color: isDark ? Colors.grey[300] : const Color(0xFF374151),
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 11.h),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
                  ),
                  child: Text(
                    'Request',
                    style: TextStyle(fontSize: 13.5.sp, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label, {bool hasCalendarIcon = false, bool isDark = false}) {
    return Row(
      children: [
        Text(
          '* ',
          style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 14.sp),
        ),
        if (hasCalendarIcon) ...[
          Icon(Icons.calendar_today_outlined, size: 14.sp, color: const Color(0xFF2563EB)),
          SizedBox(width: 5.w),
        ],
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.grey[300] : const Color(0xFF374151),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Samurai Moon Painter (Matches Image 3 bill proof visual exactly)
// ---------------------------------------------------------------------------
class _SamuraiMoonPainter extends CustomPainter {
  const _SamuraiMoonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Black night background
    final bgPaint = Paint()..color = const Color(0xFF030712);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    final center = Offset(size.width / 2, size.height * 0.50);
    final moonRadius = size.height * 0.36;

    // 2. Glowing Moon
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFCC33),
          const Color(0xFFF59E0B),
          const Color(0xFFD97706),
          const Color(0xFF92400E).withValues(alpha: 0.0),
        ],
        stops: const [0.4, 0.7, 0.9, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: moonRadius * 1.15));
    canvas.drawCircle(center, moonRadius * 1.15, glowPaint);

    final moonPaint = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xFFFEF3C7), Color(0xFFFBBF24), Color(0xFFD97706)],
        stops: [0.3, 0.75, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: moonRadius));
    canvas.drawCircle(center, moonRadius, moonPaint);

    // 3. Ground grass curve
    final groundPath = Path();
    final groundY = size.height * 0.74;
    groundPath.moveTo(0, size.height);
    groundPath.lineTo(0, groundY + 12);
    groundPath.quadraticBezierTo(size.width / 2, groundY - 14, size.width, groundY + 12);
    groundPath.lineTo(size.width, size.height);
    groundPath.close();
    final groundPaint = Paint()..color = const Color(0xFF030712);
    canvas.drawPath(groundPath, groundPaint);

    // 4. Samurai Silhouette
    final samuraiPaint = Paint()
      ..color = const Color(0xFF030712)
      ..style = PaintingStyle.fill;
    final sx = center.dx;
    final sy = groundY - 2;

    // Legs / Hakama robe
    final robePath = Path();
    robePath.moveTo(sx - 14, sy);
    robePath.lineTo(sx - 8, sy - 42);
    robePath.lineTo(sx + 8, sy - 42);
    robePath.lineTo(sx + 14, sy);
    robePath.close();
    canvas.drawPath(robePath, samuraiPaint);

    // Torso / Kimono
    canvas.drawRect(Rect.fromLTWH(sx - 7, sy - 58, 14, 20), samuraiPaint);

    // Jingasa / Kasa conical hat
    final hatPath = Path();
    hatPath.moveTo(sx - 20, sy - 60);
    hatPath.quadraticBezierTo(sx, sy - 72, sx + 20, sy - 60);
    hatPath.quadraticBezierTo(sx, sy - 64, sx - 20, sy - 60);
    hatPath.close();
    canvas.drawPath(hatPath, samuraiPaint);

    // Ribbon / hair in wind
    final ribbonPath = Path();
    ribbonPath.moveTo(sx + 8, sy - 62);
    ribbonPath.quadraticBezierTo(sx + 22, sy - 68, sx + 32, sy - 64);
    final ribbonPaint = Paint()
      ..color = const Color(0xFF030712)
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke;
    canvas.drawPath(ribbonPath, ribbonPaint);

    // Katana Sword
    final swordPath = Path();
    swordPath.moveTo(sx - 10, sy - 46);
    swordPath.lineTo(sx + 26, sy - 34);
    final swordPaint = Paint()
      ..color = const Color(0xFF030712)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    canvas.drawPath(swordPath, swordPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../providers/auth_provider.dart';
import '../providers/business_provider.dart';
import '../utils/l10n.dart';
import '../models/invoice.dart';

class InvoiceDetailScreen extends StatefulWidget {
  final String invoiceId;
  const InvoiceDetailScreen({super.key, required this.invoiceId});

  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends State<InvoiceDetailScreen> {
  bool _isLoading = true;
  Invoice? _invoice;

  @override
  void initState() {
    super.initState();
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    final invoiceProvider = Provider.of<InvoiceProvider>(context, listen: false);
    // Find in local list first, then maybe fetch from API if needed
    // For now, let's just find it in the provider
    try {
      final inv = invoiceProvider.invoices.firstWhere((i) => i.id == widget.invoiceId);
      setState(() {
        _invoice = inv;
        _isLoading = false;
      });
    } catch (e) {
      // If not found in list, fetch all again (or we could have a fetchById)
      await invoiceProvider.fetchInvoices();
      if (mounted) {
        try {
          final inv = invoiceProvider.invoices.firstWhere((i) => i.id == widget.invoiceId);
          setState(() {
            _invoice = inv;
            _isLoading = false;
          });
        } catch (e) {
          context.pop();
        }
      }
    }
  }

  void _showCollectionDialog() {
    if (_invoice == null) return;
    final TextEditingController amountCtrl = TextEditingController(text: _invoice!.pendingAmount.toString());
    DateTime? selectedNewDueDate = _invoice!.dueDate;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(L10n.getTranslation('invoicedetails.collectpaymenttitle', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(fontWeight: FontWeight.w900)),
              Text('Invoice #${_invoice!.invoiceNo}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(L10n.getTranslation('invoicedetails.balancedue', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(color: Colors.grey)),
                  Text('₹${_invoice!.pendingAmount}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: L10n.getTranslation('invoicedetails.collectpaymenttitle', Provider.of<AuthProvider>(context, listen: false).languageCode),
                  prefixIcon: const Icon(LucideIcons.indianRupee),
                  filled: true,
                  fillColor: const Color(0xFFF1F5F9),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  Provider.of<AuthProvider>(context, listen: false).languageCode == 'hi' ? 'अगली देय तिथि (वैकल्पिक)' : 'Next Due Date (Optional)',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: selectedNewDueDate ?? DateTime.now().add(const Duration(days: 7)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    builder: (context, child) {
                      return Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: const ColorScheme.light(
                            primary: Color(0xFF1B5E20),
                          ),
                        ),
                        child: child!,
                      );
                    },
                  );
                  if (picked != null) {
                    setDialogState(() => selectedNewDueDate = picked);
                  }
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(LucideIcons.calendar, color: Color(0xFF1B5E20), size: 18),
                      const SizedBox(width: 12),
                      Text(
                        selectedNewDueDate != null ? DateFormat('dd MMM yyyy').format(selectedNewDueDate!) : (Provider.of<AuthProvider>(context, listen: false).languageCode == 'hi' ? 'तिथि चुनें' : 'Select Date'),
                        style: TextStyle(
                          color: selectedNewDueDate != null ? Colors.black : Colors.grey[600],
                          fontWeight: selectedNewDueDate != null ? FontWeight.bold : FontWeight.normal,
                          fontSize: 14,
                        ),
                      ),
                      if (selectedNewDueDate != null) ...[
                        const Spacer(),
                        GestureDetector(
                          onTap: () => setDialogState(() => selectedNewDueDate = null),
                          child: const Icon(LucideIcons.x, color: Colors.grey, size: 16),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(L10n.getTranslation('common.cancel', Provider.of<AuthProvider>(context, listen: false).languageCode))),
            ElevatedButton(
              onPressed: isSaving ? null : () async {
                final amount = double.tryParse(amountCtrl.text) ?? 0;
                if (amount <= 0) return;
                
                setDialogState(() => isSaving = true);
                final success = await Provider.of<InvoiceProvider>(context, listen: false).collectPayment(_invoice!.id, amount, selectedNewDueDate?.toIso8601String());
                if (success && mounted) {
                  await _fetchDetails();
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.getTranslation('invoicedetails.ledgerupdated', Provider.of<AuthProvider>(context, listen: false).languageCode))));
                } else {
                  setDialogState(() => isSaving = false);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B5E20), foregroundColor: Colors.white),
              child: isSaving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : Text(L10n.getTranslation('invoicedetails.confirmreceived', Provider.of<AuthProvider>(context, listen: false).languageCode)),
            ),
          ],
        ),
      ),
    );
  }

  void _showHistoryDialog() {
    if (_invoice == null) return;
    final lang = Provider.of<AuthProvider>(context, listen: false).languageCode;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(L10n.getTranslation('invoicedetails.paymenthistory', lang), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(LucideIcons.x)),
              ],
            ),
            const SizedBox(height: 16),
            if (_invoice!.paymentHistory.isEmpty)
               Center(child: Padding(
                 padding: const EdgeInsets.all(32.0),
                 child: Text(L10n.getTranslation('ledger.notransactions', lang)),
               ))
            else
              ...(_invoice!.paymentHistory as List).reversed.map((payment) {
                final date = DateTime.parse(payment['date']).toLocal();
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(backgroundColor: Colors.green.withOpacity(0.1), child: const Icon(LucideIcons.check, color: Colors.green, size: 16)),
                  title: Text('₹${payment['amount']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(DateFormat('dd MMM yyyy, hh:mm a').format(date)),
                  trailing: Text(payment['note'] ?? '', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                );
              }).toList(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Future<void> _generateAndPrintPdf() async {
    if (_invoice == null) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final shopName = authProvider.user?['shopName'] ?? authProvider.user?['shopId']?['name'] ?? 'Krishi Seva';
    final shopMobile = authProvider.user?['mobile'] ?? '';
    final shopAddress = authProvider.user?['shopId']?['address'] ?? '';
    final shopGst = authProvider.user?['shopId']?['gstNumber'] ?? '';

    final pdf = pw.Document();
    final font = await PdfGoogleFonts.robotoRegular();
    final boldFont = await PdfGoogleFonts.robotoBold();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(
          base: font,
          bold: boldFont,
        ),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // HEADER SECTION
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(shopName.toUpperCase(), style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.green900)),
                      pw.SizedBox(height: 4),
                      pw.Text(shopAddress, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                      pw.Text('Phone: +91 $shopMobile', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                      if (shopGst.isNotEmpty)
                        pw.Container(
                          margin: const pw.EdgeInsets.only(top: 4),
                          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: pw.BoxDecoration(color: PdfColors.grey200, borderRadius: pw.BorderRadius.circular(4)),
                          child: pw.Text('GSTIN: $shopGst', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                        ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('TAX INVOICE', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800)),
                      pw.SizedBox(height: 4),
                      pw.Text('No: #${_invoice!.invoiceNo}', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                      pw.Text('Date: ${DateFormat('dd-MMM-yyyy').format(_invoice!.createdAt)}', style: const pw.TextStyle(fontSize: 11)),
                    ],
                  ),
                ],
              ),
              
              pw.SizedBox(height: 20),
              pw.Divider(thickness: 1, color: PdfColors.grey300),
              pw.SizedBox(height: 20),

              // CUSTOMER & BILLING INFO
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('BILL TO:', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.grey600)),
                        pw.SizedBox(height: 4),
                        pw.Text(_invoice!.customerName, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                        pw.Text('Contact: Registered Customer', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                      ],
                    ),
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: pw.BoxDecoration(
                      color: _invoice!.pendingAmount <= 0 ? PdfColors.green50 : PdfColors.red50,
                      borderRadius: pw.BorderRadius.circular(8),
                      border: pw.Border.all(color: _invoice!.pendingAmount <= 0 ? PdfColors.green200 : PdfColors.red200)
                    ),
                    child: pw.Text(
                      _invoice!.pendingAmount <= 0 ? 'PAID' : 'PENDING',
                      style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: _invoice!.pendingAmount <= 0 ? PdfColors.green800 : PdfColors.red800)
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 30),

              // ITEMS TABLE
              pw.Table(
                columnWidths: {
                  0: const pw.FlexColumnWidth(3),
                  1: const pw.FlexColumnWidth(1),
                  2: const pw.FlexColumnWidth(1.5),
                  3: const pw.FlexColumnWidth(1.5),
                },
                children: [
                  // Table Header
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                    children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(10), child: pw.Text('DESCRIPTION', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))),
                      pw.Padding(padding: const pw.EdgeInsets.all(10), child: pw.Text('QTY', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.center)),
                      pw.Padding(padding: const pw.EdgeInsets.all(10), child: pw.Text('UNIT PRICE', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.right)),
                      pw.Padding(padding: const pw.EdgeInsets.all(10), child: pw.Text('TOTAL', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.right)),
                    ],
                  ),
                  // Table Body
                  ...?_invoice!.items?.map((item) => pw.TableRow(
                    children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(10), child: pw.Text(item['productName'] ?? '', style: const pw.TextStyle(fontSize: 10))),
                      pw.Padding(padding: const pw.EdgeInsets.all(10), child: pw.Text(item['quantity'].toString(), style: const pw.TextStyle(fontSize: 10), textAlign: pw.TextAlign.center)),
                      pw.Padding(padding: const pw.EdgeInsets.all(10), child: pw.Text('₹${item['price']}', style: const pw.TextStyle(fontSize: 10), textAlign: pw.TextAlign.right)),
                      pw.Padding(padding: const pw.EdgeInsets.all(10), child: pw.Text('₹${item['total']}', style: const pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.right)),
                    ],
                  )).toList(),
                ],
              ),

              pw.SizedBox(height: 24),
              pw.Divider(thickness: 0.5, color: PdfColors.grey300),
              pw.SizedBox(height: 12),

              // SUMMARY & TOTALS
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Terms & Payment Info
                  pw.Expanded(
                    flex: 1,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('PAYMENT DETAILS:', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColors.grey600)),
                        pw.SizedBox(height: 4),
                        pw.Text('Paid Amount: ₹${_invoice!.paidAmount}', style: const pw.TextStyle(fontSize: 9)),
                        pw.Text('Balance Amount: ₹${_invoice!.pendingAmount}', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: _invoice!.pendingAmount > 0 ? PdfColors.red800 : PdfColors.black)),
                        pw.SizedBox(height: 16),
                        pw.Text('TERMS & CONDITIONS:', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColors.grey600)),
                        pw.Text('1. Goods once sold will not be taken back.', style: const pw.TextStyle(fontSize: 7)),
                        pw.Text('2. All disputes are subject to local jurisdiction.', style: const pw.TextStyle(fontSize: 7)),
                        pw.Text('3. This is a computer generated invoice.', style: const pw.TextStyle(fontSize: 7)),
                      ],
                    ),
                  ),
                  // Totals
                  pw.Expanded(
                    flex: 1,
                    child: pw.Column(
                      children: [
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('Subtotal:', style: const pw.TextStyle(fontSize: 10)),
                            pw.Text('₹${_invoice!.subtotal.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 10)),
                          ],
                        ),
                        pw.SizedBox(height: 4),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('Tax (${_invoice!.taxPercent}%):', style: const pw.TextStyle(fontSize: 10)),
                            pw.Text('₹${_invoice!.taxAmount.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 10)),
                          ],
                        ),
                        pw.SizedBox(height: 8),
                        pw.Container(
                          padding: const pw.EdgeInsets.all(8),
                          decoration: const pw.BoxDecoration(color: PdfColors.green900),
                          child: pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text('GRAND TOTAL:', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.white)),
                              pw.Text('₹${_invoice!.grandTotal.toStringAsFixed(2)}', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.white)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              pw.Spacer(),

              // SIGNATURE SECTION
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Customer Signature', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
                      pw.SizedBox(height: 30),
                      pw.Container(width: 120, height: 1, color: PdfColors.grey400),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('For, $shopName', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                      pw.SizedBox(height: 30),
                      pw.Text('Authorized Signature', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
                      pw.SizedBox(height: 5),
                      pw.Container(width: 120, height: 1, color: PdfColors.grey400),
                    ],
                  ),
                ],
              ),
              
              pw.SizedBox(height: 20),
              pw.Center(
                child: pw.Text('~~~ Thank you for choosing Krishi Seva ~~~', style: pw.TextStyle(fontSize: 9, fontStyle: pw.FontStyle.italic, color: PdfColors.grey500)),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: Color(0xFF1B5E20))));
    }

    if (_invoice == null) {
      return const Scaffold(body: Center(child: Text('Invoice not found')));
    }

    final bool isPaid = _invoice!.pendingAmount <= 0;
    final bool isUnpaid = _invoice!.paidAmount <= 0;
    final Color statusColor = isPaid ? Colors.green : (isUnpaid ? Colors.red : Colors.orange);
    final String statusLabel = isPaid ? L10n.getTranslation('status.paid', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase() : (isUnpaid ? L10n.getTranslation('status.unpaid', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase() : L10n.getTranslation('status.partial', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase());
    final statusIcon = isPaid ? LucideIcons.checkCircle2 : (isUnpaid ? LucideIcons.alertCircle : LucideIcons.clock);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft, color: Color(0xFF1E293B)),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(L10n.getTranslation('invoicedetails.title', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF1B5E20), letterSpacing: 1.5)),
            Text('#${_invoice!.invoiceNo}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.fileText, color: Color(0xFF1B5E20)),
            onPressed: _generateAndPrintPdf,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Status Card
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.05),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: statusColor.withOpacity(0.1)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(statusIcon, color: statusColor, size: 20),
                      const SizedBox(width: 8),
                      Text(statusLabel, style: TextStyle(color: statusColor, fontWeight: FontWeight.w900, letterSpacing: 1)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('#${_invoice!.invoiceNo}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('dd MMMM yyyy, hh:mm a').format(_invoice!.createdAt),
                    style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  if (_invoice!.dueDate != null && _invoice!.pendingAmount > 0) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(LucideIcons.calendar, size: 14, color: Colors.red),
                          const SizedBox(width: 6),
                          Text(
                            "${L10n.getTranslation('invoicedetails.duedate', Provider.of<AuthProvider>(context, listen: false).languageCode)}: ${DateFormat('dd MMM yyyy').format(_invoice!.dueDate!)}",
                            style: const TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Customer & Invoice Info Card
            _buildSectionCard(
              icon: LucideIcons.user,
              title: L10n.getTranslation('invoicedetails.customerdetails', Provider.of<AuthProvider>(context, listen: false).languageCode),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_invoice!.customerName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1E293B))),
                            const SizedBox(height: 4),
                            Text(_invoice!.customerMobile ?? 'No Mobile', style: const TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                      if (_invoice!.customerMobile != null && _invoice!.customerMobile!.isNotEmpty) ...[
                        GestureDetector(
                          onTap: () => launchUrl(Uri.parse('tel:${_invoice!.customerMobile}')),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: const Color(0xFF1B5E20), borderRadius: BorderRadius.circular(12)),
                            child: const Icon(LucideIcons.phone, color: Colors.white, size: 20),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () {
                            final authProvider = Provider.of<AuthProvider>(context, listen: false);
                            final user = authProvider.user;
                            final shopName = user?['shopName'] ?? user?['shopId']?['name'] ?? 'Krishi Seva';
                            
                            String mobile = _invoice!.customerMobile!.replaceAll(RegExp(r'\D'), '');
                            if (mobile.length == 10) {
                              mobile = '91$mobile';
                            }
                            
                            String dueDateEn = _invoice!.dueDate != null ? "Due Date: ${DateFormat('dd MMM yyyy').format(_invoice!.dueDate!)}" : "";
                            String dueDateHi = _invoice!.dueDate != null ? "देय तिथि: ${DateFormat('dd MMM yyyy').format(_invoice!.dueDate!)}" : "";
                            
                            final String message = '''
Hello ${_invoice!.customerName},
This is a gentle reminder from $shopName.
Your bill #${_invoice!.invoiceNo} has a pending amount of ₹${_invoice!.pendingAmount.toStringAsFixed(0)}.
$dueDateEn
Please support us by clearing the dues soon. Thank you!

नमस्ते ${_invoice!.customerName},
यह $shopName की ओर से याद दिलाने के लिए संदेश है।
आपके बिल #${_invoice!.invoiceNo} की बकाया राशि ₹${_invoice!.pendingAmount.toStringAsFixed(0)} है।
$dueDateHi
कृपया जल्द से जल्द भुगतान कर के सहयोग करें। धन्यवाद!''';

                            final encodedMsg = Uri.encodeComponent(message.trim());
                            final whatsappUrl = Uri.parse('https://wa.me/$mobile?text=$encodedMsg');
                            launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: const Color(0xFF1B5E20), borderRadius: BorderRadius.circular(12)),
                            child: const FaIcon(FontAwesomeIcons.whatsapp, color: Colors.white, size: 20),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const Divider(height: 32),
                  _buildSummaryRow(L10n.getTranslation('invoicedetails.date', Provider.of<AuthProvider>(context, listen: false).languageCode), DateFormat('dd MMM yyyy').format(_invoice!.createdAt)),
                  if (_invoice!.dueDate != null && _invoice!.pendingAmount > 0) ...[
                    const SizedBox(height: 8),
                    _buildSummaryRow(L10n.getTranslation('invoicedetails.duedate', Provider.of<AuthProvider>(context, listen: false).languageCode), DateFormat('dd MMM yyyy').format(_invoice!.dueDate!), color: Colors.red, bold: true),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Items Card
            _buildSectionCard(
              icon: LucideIcons.receipt,
              title: L10n.getTranslation('invoicedetails.itemspurchased', Provider.of<AuthProvider>(context, listen: false).languageCode),
              child: Column(
                children: [
                  ...?_invoice!.items?.map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item['productName'] ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                              Text('${item['quantity']} Unit x ₹${item['price']}', style: const TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                            ],
                          ),
                        ),
                        Text('₹${(item['total'] ?? 0).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      ],
                    ),
                  )).toList(),
                  const Divider(height: 24),
                  _buildSummaryRow(L10n.getTranslation('invoicedetails.subtotal', Provider.of<AuthProvider>(context, listen: false).languageCode), '₹${_invoice!.subtotal.toStringAsFixed(2)}'),
                  _buildSummaryRow('${L10n.getTranslation('invoicedetails.tax', Provider.of<AuthProvider>(context, listen: false).languageCode)} (${_invoice!.taxPercent}%)', '₹${_invoice!.taxAmount.toStringAsFixed(2)}'),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(L10n.getTranslation('invoicedetails.grandtotal', Provider.of<AuthProvider>(context, listen: false).languageCode), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18))),
                      const SizedBox(width: 8),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('₹${_invoice!.grandTotal.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: Color(0xFF1B5E20))),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Payment Summary
            _buildSectionCard(
              icon: LucideIcons.creditCard,
              title: L10n.getTranslation('invoicedetails.paymentsummary', Provider.of<AuthProvider>(context, listen: false).languageCode),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _buildPaymentStat(L10n.getTranslation('invoicedetails.totalreceived', Provider.of<AuthProvider>(context, listen: false).languageCode), '₹${_invoice!.paidAmount}', Colors.green),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildPaymentStat(L10n.getTranslation('invoicedetails.balancedue', Provider.of<AuthProvider>(context, listen: false).languageCode), '₹${_invoice!.pendingAmount}', Colors.red),
                      ),
                    ],
                  ),
                  if (!isPaid) ...[
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: SizedBox(
                            height: 54,
                            child: ElevatedButton.icon(
                              onPressed: _showCollectionDialog,
                              icon: const Icon(LucideIcons.indianRupee, size: 18, color: Colors.white),
                              label: Text(L10n.getTranslation('invoicedetails.collectbalance', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Colors.white)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF1B5E20),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                elevation: 4,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 1,
                          child: SizedBox(
                            height: 54,
                            child: OutlinedButton(
                              onPressed: _showHistoryDialog,
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Color(0xFF1B5E20)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              ),
                              child: const Icon(LucideIcons.history, color: Color(0xFF1B5E20)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: OutlinedButton.icon(
                        onPressed: _showHistoryDialog,
                        icon: const Icon(LucideIcons.history, size: 18),
                        label: Text(L10n.getTranslation('invoicedetails.paymenthistory', Provider.of<AuthProvider>(context, listen: false).languageCode).toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF1B5E20),
                          side: const BorderSide(color: Color(0xFF1B5E20)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({required IconData icon, required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF1B5E20), size: 18),
              const SizedBox(width: 8),
              Text(title.toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF64748B), letterSpacing: 0.5)),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {Color? color, bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: TextStyle(color: const Color(0xFF64748B), fontWeight: bold ? FontWeight.bold : FontWeight.w500))),
          const SizedBox(width: 8),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: TextStyle(fontWeight: bold ? FontWeight.w900 : FontWeight.w700, color: color ?? const Color(0xFF1E293B))),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentStat(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: color.withOpacity(0.8), fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}

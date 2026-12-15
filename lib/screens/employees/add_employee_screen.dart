import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../app/theme/app_colors.dart';
import '../../models/employee_model.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class AddEmployeeScreen extends StatefulWidget {
  final Function(EmployeeModel)? onAdd;

  const AddEmployeeScreen({super.key, this.onAdd});

  @override
  State<AddEmployeeScreen> createState() => _AddEmployeeScreenState();
}

class _AddEmployeeScreenState extends State<AddEmployeeScreen> {
  final _fileNoController = TextEditingController(text: 'VAL/2026/0115');
  final _propertyController = TextEditingController();
  final _customerController = TextEditingController();
  final _bankController = TextEditingController();
  final _locationController = TextEditingController();
  final _dateController = TextEditingController(text: '20 Nov 2026');
  final String _status = 'New';

  @override
  void dispose() {
    _fileNoController.dispose();
    _propertyController.dispose();
    _customerController.dispose();
    _bankController.dispose();
    _locationController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (_propertyController.text.isNotEmpty && _customerController.text.isNotEmpty) {
      final task = EmployeeModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        fileNo: _fileNoController.text,
        propertyName: _propertyController.text,
        customerName: _customerController.text,
        bankName: _bankController.text.isEmpty ? 'HDFC Bank' : _bankController.text,
        location: _locationController.text.isEmpty ? 'Chennai' : _locationController.text,
        date: _dateController.text,
        status: _status,
      );
      widget.onAdd?.call(task);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('New inspection task added successfully!')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all required fields'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkScaffold : AppColors.scaffoldBackground,
      appBar: AppBar(
        title: Text('Add Site Inspection Task', style: TextStyle(fontSize: 18.sp)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16.r),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 520.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CustomTextField(
                    controller: _fileNoController,
                    labelText: 'File Number',
                    prefixIcon: Icons.tag,
                  ),
                  SizedBox(height: 12.h),
                  CustomTextField(
                    controller: _propertyController,
                    labelText: 'Property Name *',
                    hintText: 'e.g. Anandha Nilayam Villa',
                    prefixIcon: Icons.home_work_outlined,
                  ),
                  SizedBox(height: 12.h),
                  CustomTextField(
                    controller: _customerController,
                    labelText: 'Customer / Applicant *',
                    hintText: 'e.g. Ramesh Kumar',
                    prefixIcon: Icons.person_outline,
                  ),
                  SizedBox(height: 12.h),
                  CustomTextField(
                    controller: _bankController,
                    labelText: 'Bank Name',
                    hintText: 'e.g. ICICI Bank',
                    prefixIcon: Icons.account_balance_outlined,
                  ),
                  SizedBox(height: 12.h),
                  CustomTextField(
                    controller: _locationController,
                    labelText: 'Location / City',
                    hintText: 'e.g. Coimbatore',
                    prefixIcon: Icons.location_on_outlined,
                  ),
                  SizedBox(height: 12.h),
                  CustomTextField(
                    controller: _dateController,
                    labelText: 'Inspection Date',
                    prefixIcon: Icons.calendar_today_outlined,
                  ),
                  SizedBox(height: 24.h),
                  CustomButton(
                    text: 'Save Task',
                    onPressed: _handleSubmit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

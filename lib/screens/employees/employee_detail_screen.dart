import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/theme/ant_design_theme.dart';
import '../../app/theme/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/employee_model.dart';
import '../../providers/employee_provider.dart';
import '../../services/voice_recorder_service.dart';
import '../../tracking/tracking_manager.dart';
import '../../tracking/tracking_status_banner.dart';
import '../../widgets/whatsapp_voice_recorder.dart';

class EmployeeDetailScreen extends StatefulWidget {
  final EmployeeModel task;
  final EmployeeProvider? provider;
  final VoiceRecorderService? voiceRecorderService;

  const EmployeeDetailScreen({
    super.key,
    required this.task,
    this.provider,
    this.voiceRecorderService,
  });

  @override
  State<EmployeeDetailScreen> createState() => _EmployeeDetailScreenState();
}

class _BuildingFloorRow {
  TextEditingController? _floorController;
  TextEditingController get floorController =>
      _floorController ??= TextEditingController();
  TextEditingController roofHeightController;
  TextEditingController flooringController;
  TextEditingController yocAgeController;
  String buildingCondition = '';
  String propertyType = '';
  String workCompleted;
  TextEditingController workCompletedController;
  TextEditingController areaController;

  _BuildingFloorRow({
    required String floor,
    String roofHeight = '',
    String flooring = '',
    String yocAge = '',
    this.workCompleted = '',
    String customWorkCompleted = '',
    String area = '',
  }) : _floorController = TextEditingController(text: floor),
       roofHeightController = TextEditingController(text: roofHeight),
       flooringController = TextEditingController(text: flooring),
       yocAgeController = TextEditingController(text: yocAge),
       workCompletedController = TextEditingController(
         text: customWorkCompleted.isNotEmpty
             ? customWorkCompleted
             : (workCompleted.isNotEmpty ? workCompleted : ''),
       ),
       areaController = TextEditingController(text: area);

  void dispose() {
    _floorController?.dispose();
    roofHeightController.dispose();
    flooringController.dispose();
    yocAgeController.dispose();
    workCompletedController.dispose();
    areaController.dispose();
  }
}

class _PropertyOccupancyRow {
  TextEditingController? _floorController;
  TextEditingController get floorController =>
      _floorController ??= TextEditingController();
  String occupiedBy;
  TextEditingController detailsController;

  _PropertyOccupancyRow({
    required String floor,
    required this.occupiedBy,
    required String details,
  }) : _floorController = TextEditingController(text: floor),
       detailsController = TextEditingController(text: details);

  void dispose() {
    _floorController?.dispose();
    detailsController.dispose();
  }
}

class _BoundaryMeasurementRow {
  TextEditingController? _directionController;
  TextEditingController get directionController =>
      _directionController ??= TextEditingController();
  TextEditingController measurementController;
  TextEditingController boundaryController;

  _BoundaryMeasurementRow({
    required String direction,
    required String measurement,
    required String boundary,
  }) : _directionController = TextEditingController(text: direction),
       measurementController = TextEditingController(text: measurement),
       boundaryController = TextEditingController(text: boundary);

  void dispose() {
    _directionController?.dispose();
    measurementController.dispose();
    boundaryController.dispose();
  }
}

class _InspectionPhotoSlot {
  final String id;
  final String title;
  final String subtitle;
  String? filePath;
  String? fileName;

  _InspectionPhotoSlot({
    required this.id,
    required this.title,
    required this.subtitle,
  });
}

class _EvidenceItem {
  final String id;
  final String name;
  // 'Photo', 'Video', 'Audio', 'Property Document', 'Supporting Document' (legacy 'Document')
  final String type;
  final String size;
  final String time;
  final String? filePath;

  _EvidenceItem({
    required this.id,
    required this.name,
    required this.type,
    required this.size,
    required this.time,
    this.filePath,
  });
}

// ---------------------------------------------------------------------------
// Real Interactive Drawing & Sketching Custom Painter
// ---------------------------------------------------------------------------
class _SketchPainter extends CustomPainter {
  final List<List<Offset>> strokes;
  final Color color;
  final double strokeWidth;

  _SketchPainter({
    required this.strokes,
    required this.color,
    this.strokeWidth = 3.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Blueprint architectural grid background
    final gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 0.6;
    for (double x = 0; x < size.width; x += 22) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += 22) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      if (stroke.length == 1) {
        canvas.drawCircle(
          stroke.first,
          strokeWidth / 2,
          paint..style = PaintingStyle.fill,
        );
        paint.style = PaintingStyle.stroke;
      } else {
        final path = Path();
        path.moveTo(stroke.first.dx, stroke.first.dy);
        for (int i = 1; i < stroke.length; i++) {
          path.lineTo(stroke[i].dx, stroke[i].dy);
        }
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SketchPainter oldDelegate) => true;
}

// ---------------------------------------------------------------------------
// Interactive Drawing Canvas Dialog (Touch & Drag Drawing)
// ---------------------------------------------------------------------------
class _SketchCanvasDialog extends StatefulWidget {
  final bool isBuildingPlan;
  final List<List<Offset>> initialStrokes;
  final Function(List<List<Offset>> strokes, String description) onSaved;

  const _SketchCanvasDialog({
    required this.isBuildingPlan,
    required this.initialStrokes,
    required this.onSaved,
  });

  @override
  State<_SketchCanvasDialog> createState() => _SketchCanvasDialogState();
}

class _SketchCanvasDialogState extends State<_SketchCanvasDialog> {
  late List<List<Offset>> _strokes;
  List<Offset> _currentStroke = [];
  Color _selectedColor = const Color(0xFF1E40AF);
  double _strokeWidth = 3.0;

  @override
  void initState() {
    super.initState();
    _strokes = widget.initialStrokes.map((s) => List<Offset>.from(s)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      insetPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 20.h),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
      titlePadding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 8.h),
      contentPadding: EdgeInsets.symmetric(horizontal: 16.w),
      title: Row(
        children: [
          Icon(Icons.draw_rounded, color: AntColors.primary, size: 20.sp),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              widget.isBuildingPlan
                  ? 'Building Plan Sketch'
                  : 'Site / Land Plan Sketch',
              style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          if (_strokes.isNotEmpty) ...[
            SizedBox(width: 4.w),
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _strokes.clear();
                  _currentStroke.clear();
                });
              },
              icon: Icon(
                Icons.refresh_rounded,
                size: 14.sp,
                color: Colors.redAccent,
              ),
              label: Text(
                'Clear',
                style: TextStyle(fontSize: 11.sp, color: Colors.redAccent),
              ),
              style: TextButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Palette Bar with horizontal scroll to prevent overflow on any phone
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.only(bottom: 8.h),
                child: Row(
                  children: [
                    Text(
                      'Color: ',
                      style: TextStyle(fontSize: 11.sp, color: Colors.grey),
                    ),
                    SizedBox(width: 2.w),
                    _buildColorDot(const Color(0xFF1E40AF)), // Blue
                    _buildColorDot(const Color(0xFF0F172A)), // Black
                    _buildColorDot(const Color(0xFFDC2626)), // Red
                    _buildColorDot(const Color(0xFF16A34A)), // Green
                    SizedBox(width: 8.w),
                    Text(
                      'Pen: ',
                      style: TextStyle(fontSize: 11.sp, color: Colors.grey),
                    ),
                    _buildWidthOption(2.0, 'Thin'),
                    _buildWidthOption(3.5, 'Med'),
                    _buildWidthOption(5.0, 'Thick'),
                  ],
                ),
              ),

              // Canvas with real interactive touch-and-drag sketching
              ClipRRect(
                borderRadius: BorderRadius.circular(12.r),
                child: Container(
                  height: 230.h.clamp(170.0, 260.0),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: const Color(0xFFCBD5E1),
                      width: 1.2,
                    ),
                  ),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (details) {
                      setState(() {
                        _currentStroke = [details.localPosition];
                        _strokes.add(_currentStroke);
                      });
                    },
                    onPanUpdate: (details) {
                      setState(() {
                        _currentStroke.add(details.localPosition);
                      });
                    },
                    onPanEnd: (details) {
                      setState(() {
                        _currentStroke = [];
                      });
                    },
                    onTapDown: (details) {
                      setState(() {
                        _strokes.add([details.localPosition]);
                      });
                    },
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CustomPaint(
                          painter: _SketchPainter(
                            strokes: _strokes,
                            color: _selectedColor,
                            strokeWidth: _strokeWidth,
                          ),
                        ),
                        Positioned(
                          top: 8.h,
                          left: 8.w,
                          child: IgnorePointer(
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8.w,
                                vertical: 3.h,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(6.r),
                                border: Border.all(
                                  color: const Color(0xFF86EFAC),
                                ),
                              ),
                              child: Text(
                                '===== ROAD =====',
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF15803D),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (_strokes.isEmpty)
                          IgnorePointer(
                            child: Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 12.w),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.gesture_rounded,
                                      size: 36.sp,
                                      color: Colors.blue[300],
                                    ),
                                    SizedBox(height: 6.h),
                                    Text(
                                      widget.isBuildingPlan
                                          ? 'Interactive Floor Layout Canvas\n[Touch and drag with finger to draw partitions]'
                                          : 'Interactive Site Plan Canvas\n[Touch and drag with finger to draw boundary shape]',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 11.sp,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                'Touch and drag to draw boundaries & layout',
                style: TextStyle(
                  fontSize: 10.sp,
                  color: Colors.grey,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        AntButton.defaultBtn(
          text: 'Cancel',
          onPressed: () => Navigator.of(context).pop(),
          height: 34,
        ),
        AntButton.primary(
          text: 'Save Sketch',
          icon: Icons.check_rounded,
          onPressed: () {
            widget.onSaved(
              _strokes,
              _strokes.isEmpty
                  ? 'Empty Sketch'
                  : 'Hand-Drawn Sketch (${_strokes.length} lines)',
            );
            Navigator.of(context).pop();
          },
          height: 34,
        ),
      ],
    );
  }

  Widget _buildColorDot(Color color) {
    final isSelected = _selectedColor == color;
    return GestureDetector(
      onTap: () => setState(() => _selectedColor = color),
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 3.w),
        width: 17.r,
        height: 17.r,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? Colors.black : Colors.transparent,
            width: isSelected ? 2 : 0,
          ),
        ),
      ),
    );
  }

  Widget _buildWidthOption(double width, String label) {
    final isSelected = _strokeWidth == width;
    return GestureDetector(
      onTap: () => setState(() => _strokeWidth = width),
      child: Container(
        margin: EdgeInsets.only(left: 3.w),
        padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF1E40AF) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(4.r),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 9.5.sp,
            color: isSelected ? Colors.white : const Color(0xFF475569),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _EmployeeDetailScreenState extends State<EmployeeDetailScreen> {
  static const MethodChannel _mediaChannel = MethodChannel(
    'com.example.employee/media_picker',
  );

  int _currentStage = 0;
  String _status = 'Accepted';
  bool _isDraft = false;
  bool _isServerLocked = false;
  bool _isSubmittingOrSaving = false;
  DateTime? _completedAt;
  Timer? _editWindowTimer;
  bool _isAssignmentExpanded = true;
  bool _isDocumentsExpanded = false;
  bool _isGpsExpanded = false;
  List<RelatedDocumentModel> _relatedDocuments = const [];
  List<String> _reworkNotes = const [];

  Duration get _remainingEditDuration {
    if (_completedAt == null) return Duration.zero;
    final elapsed = DateTime.now().difference(_completedAt!);
    final remaining = EmployeeModel.editGracePeriod - elapsed;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  bool get _isFormLocked {
    if (_isServerLocked) return true;
    if (_currentStage < 4) return false;
    if (_completedAt == null) return true;
    return _remainingEditDuration == Duration.zero;
  }

  String get _remainingEditLabel {
    final rem = _remainingEditDuration;
    final mins = rem.inMinutes;
    final secs = rem.inSeconds % 60;
    if (mins > 0) {
      return '$mins min ${secs.toString().padLeft(2, '0')} sec left';
    }
    return '$secs sec left';
  }

  String? _visitStartedTime;
  String? _startLocation;
  String? _arrivedTime;
  String? _arrivalLocation;
  String? _distanceToProperty;

  // Stages: Accept -> Start Visit -> Arrived -> Inspection -> Submitted
  final List<String> _stages = [
    'Accept',
    'Start Visit',
    'Arrived',
    'Inspection',
    'Submitted',
  ];

  // ---------------------------------------------------------------------------
  // Section I. General Information Controllers & State
  // ---------------------------------------------------------------------------
  final TextEditingController _siteVisitedByController =
      TextEditingController();
  final TextEditingController _dateTimeController = TextEditingController();
  final TextEditingController _bankBranchController = TextEditingController();
  String _selectedLoanType = 'Mortgage (LAP)';
  final List<String> _loanTypeOptions = [
    'Mortgage (LAP)',
    'Purchase',
    'Top up / Revaluation / Take over',
    'Construction Loan',
    'Stage',
    'Completion',
  ];
  final TextEditingController _loanAmountController = TextEditingController();
  final TextEditingController _ownerNameController = TextEditingController();
  final TextEditingController _phoneAndAddressController =
      TextEditingController();
  final TextEditingController _personMetController = TextEditingController();
  final TextEditingController _relationWithApplicantController =
      TextEditingController(text: 'Self');
  final TextEditingController _propertyAddressController =
      TextEditingController();
  final TextEditingController _gpsLatitudeController = TextEditingController();
  final TextEditingController _gpsLongitudeController = TextEditingController();

  // ---------------------------------------------------------------------------
  // Section II. Surrounding Area & Road Details State
  // ---------------------------------------------------------------------------
  String _selectedSurroundingArea = 'Residential';
  final List<String> _surroundingAreaOptions = [
    'Residential',
    'Agri',
    'Commercial',
    'Mix (Resi / Agri / Comm)',
  ];
  final TextEditingController _roadWidthController = TextEditingController(
    text: '30',
  );
  String _selectedRoadType = 'Tar';
  final TextEditingController _landRateController = TextEditingController();
  final TextEditingController _rentAmountController = TextEditingController(
    text: '15000',
  );

  // ---------------------------------------------------------------------------
  // Section III. Property Type & Occupancy State
  // ---------------------------------------------------------------------------
  String _selectedPropertyType = 'Vacant Land';
  final TextEditingController _propertyTypeIfOthersController =
      TextEditingController();
  final List<_PropertyOccupancyRow> _occupancyRows = [
    _PropertyOccupancyRow(floor: 'GF', occupiedBy: '', details: ''),
    _PropertyOccupancyRow(floor: 'FF', occupiedBy: '', details: ''),
    _PropertyOccupancyRow(floor: 'SF', occupiedBy: '', details: ''),
  ];

  // ---------------------------------------------------------------------------
  // Section IV. Building Details & Amenities State
  // ---------------------------------------------------------------------------
  static const List<String> _workCompletedOptions = [
    '100% Completed',
    '95% Finishing',
    '90% Painting & Fixtures',
    '80% Flooring & Tiling',
    '70% Plastering',
    '50% Structure / Brickwork',
    '25% Plinth / Foundation',
    'Under Construction',
    'Vacant',
    'Others',
  ];

  final List<_BuildingFloorRow> _buildingFloorRows = [
    _BuildingFloorRow(floor: 'GF'),
    _BuildingFloorRow(floor: 'FF'),
    _BuildingFloorRow(floor: 'SF'),
    _BuildingFloorRow(floor: 'TF'),
    _BuildingFloorRow(floor: 'Others'),
  ];
  final Set<String> _selectedAmenities = {};
  final TextEditingController _amenityDetailsController =
      TextEditingController();

  // ---------------------------------------------------------------------------
  // Section V. Boundary Details & Measurements State
  // ---------------------------------------------------------------------------
  final List<_BoundaryMeasurementRow> _boundaryMeasurementRows = [
    _BoundaryMeasurementRow(direction: 'North', measurement: '', boundary: ''),
    _BoundaryMeasurementRow(direction: 'South', measurement: '', boundary: ''),
    _BoundaryMeasurementRow(direction: 'East', measurement: '', boundary: ''),
    _BoundaryMeasurementRow(direction: 'West', measurement: '', boundary: ''),
  ];
  final TextEditingController _plotAreaController = TextEditingController(
    text: '3600',
  );
  final TextEditingController _builtUpAreaController = TextEditingController();

  // ---------------------------------------------------------------------------
  // Section VI. Site / Land Plan & Building Plan State
  // ---------------------------------------------------------------------------
  final ImagePicker _picker = ImagePicker();
  bool _hasSiteLandPlan = false;
  String? _siteLandPlanName;
  String? _siteLandPlanPath;
  List<List<Offset>> _siteLandPlanStrokes = [];
  bool _hasBuildingPlan = false;
  String? _buildingPlanName;
  String? _buildingPlanPath;
  List<List<Offset>> _buildingPlanStrokes = [];

  // ---------------------------------------------------------------------------
  // Section VII. Site Photos & Inspection Uploads State (Image 4 exact)
  // ---------------------------------------------------------------------------
  final List<_InspectionPhotoSlot> _inspectionPhotoSlots = [
    _InspectionPhotoSlot(
      id: 'front_elevation',
      title: 'FRONT ELEVATION & ROAD FACING',
      subtitle: 'Road frontage, building height, boundary gate',
    ),
    _InspectionPhotoSlot(
      id: 'approach_road',
      title: 'APPROACH ROAD & ROAD WIDTH',
      subtitle: 'Road frontage and street details',
    ),
    _InspectionPhotoSlot(
      id: 'north_south_boundaries',
      title: 'NORTH & SOUTH BOUNDARIES',
      subtitle: 'Compound wall & adjacent property lines',
    ),
    _InspectionPhotoSlot(
      id: 'east_west_boundaries',
      title: 'EAST & WEST BOUNDARIES',
      subtitle: 'Side setback & adjacent property lines',
    ),
    _InspectionPhotoSlot(
      id: 'interior_rooms',
      title: 'INTERIOR ROOMS & FINISHES',
      subtitle: 'Flooring, roofing, kitchen & bathroom condition',
    ),
  ];

  // ---------------------------------------------------------------------------
  // Section VII. Remarks & Observations State
  // ---------------------------------------------------------------------------
  final TextEditingController _remarksIfAnyController = TextEditingController();
  final TextEditingController _propertyObservationsController =
      TextEditingController();
  final TextEditingController _valuationObservationsController =
      TextEditingController();

  // ---------------------------------------------------------------------------
  // Evidence Upload & Voice Note State
  // ---------------------------------------------------------------------------
  static const String _propertyDocType = 'Property Document';
  static const String _supportingDocType = 'Supporting Document';

  final List<_EvidenceItem> _evidenceList = [];
  final List<VoiceNoteAttachment> _voiceNotes = [];

  bool _isPropertyDocumentType(String type) =>
      type == _propertyDocType || type == 'Document';

  bool _isSupportingDocumentType(String type) => type == _supportingDocType;

  bool _isDocumentType(String type) =>
      _isPropertyDocumentType(type) || _isSupportingDocumentType(type);

  bool _isImagePath(String? path) {
    if (path == null) return false;
    final lower = path.toLowerCase();
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.bmp') ||
        lower.endsWith('.heic');
  }

  @override
  void initState() {
    super.initState();
    _currentStage = widget.task.currentStage.clamp(0, 4);
    _status = widget.task.status;
    _isDraft = widget.task.isDraft;
    _isServerLocked = widget.task.isServerLocked;
    _completedAt = widget.task.completedAt;
    _relatedDocuments = widget.task.relatedDocuments;
    _reworkNotes = widget.task.reworkNotes;
    if (_currentStage >= 4 && !_isFormLocked) {
      _startEditWindowTimer();
    }

    _syncRideMetadata(widget.task);

    // Section I Controllers initialization from task data
    _dateTimeController.text = widget.task.date.isNotEmpty
        ? '${widget.task.date} 05:47 PM'
        : '23 Nov 2026 05:47 PM';
    _bankBranchController.text = widget.task.bankName.isNotEmpty
        ? widget.task.bankName
        : 'ICICI Bank, Velachery, Chennai';
    _ownerNameController.text = widget.task.customerName.isNotEmpty
        ? widget.task.customerName
        : 'Prakash Rao';
    _phoneAndAddressController.text =
        '${widget.task.customerPhone.isNotEmpty ? widget.task.customerPhone : '9876500005'} — ${widget.task.fullAddress.isNotEmpty ? widget.task.fullAddress : widget.task.location}';
    _personMetController.text = widget.task.customerName.isNotEmpty
        ? '${widget.task.customerName} (Owner)'
        : 'Prakash Rao (Owner)';
    _propertyAddressController.text = widget.task.fullAddress.isNotEmpty
        ? widget.task.fullAddress
        : '22, Lake View Road, Velachery, Chennai 600042, Chennai';

    final savedDraft = widget.provider?.inspectionDraftFor(widget.task.id);
    if (savedDraft != null) {
      _restoreInspectionDraft(savedDraft);
    }

    if (widget.provider?.useLiveBackend == true) {
      _refreshLiveTaskDetail();
    }
  }

  void _syncRideMetadata(EmployeeModel task) {
    final ride = task.rideInfo;
    if (ride != null && ride.isNotEmpty) {
      _visitStartedTime = ride['startedAt']?.toString();
      final startLoc = ride['startLocation'] ?? ride['visitStartLocation'];
      if (startLoc is Map && startLoc['lat'] != null) {
        _startLocation = '${startLoc['lat']}, ${startLoc['lng']}';
      }
      _arrivedTime = ride['arrivedAt']?.toString();
      final arrLoc = ride['arrivalLocation'];
      if (arrLoc is Map && arrLoc['lat'] != null) {
        _arrivalLocation = '${arrLoc['lat']}, ${arrLoc['lng']}';
      } else if (task.fullAddress.isNotEmpty) {
        _arrivalLocation = task.fullAddress;
      }
      final distKm = ride['arrivalDistanceKm'];
      if (distKm != null) {
        _distanceToProperty = '$distKm km';
      }
      return;
    }

    if (_currentStage >= 2) {
      _visitStartedTime = '23 Nov 2026, 05:45 PM';
      _startLocation = '9.939526° N, 78.128819° E';
    }
    if (_currentStage >= 3) {
      _arrivedTime = '23 Nov 2026, 06:12 PM';
      _arrivalLocation = task.fullAddress.isNotEmpty
          ? task.fullAddress
          : task.location;
      _distanceToProperty = '0.0 km (At site)';
    }
  }

  Future<void> _refreshLiveTaskDetail() async {
    final updated = await widget.provider?.refreshTaskDetail(widget.task.id);
    if (!mounted || updated == null) return;
    setState(() {
      _relatedDocuments = updated.relatedDocuments;
      _reworkNotes = updated.reworkNotes;
      _isServerLocked = updated.isServerLocked;
      _syncRideMetadata(updated);
      if (updated.completedAt != null) {
        _completedAt = updated.completedAt;
      }
    });
    final latestDraft = widget.provider?.inspectionDraftFor(updated.id);
    if (latestDraft != null && _evidenceList.isEmpty) {
      setState(() {
        _restoreInspectionDraft(latestDraft);
      });
    }
  }

  Map<String, Object?> _captureInspectionDraft() {
    return {
      'siteVisitedBy': _siteVisitedByController.text,
      'dateTime': _dateTimeController.text,
      'bankBranch': _bankBranchController.text,
      'loanType': _selectedLoanType,
      'loanAmount': _loanAmountController.text,
      'ownerName': _ownerNameController.text,
      'phoneAndAddress': _phoneAndAddressController.text,
      'personMet': _personMetController.text,
      'relationWithApplicant': _relationWithApplicantController.text,
      'propertyAddress': _propertyAddressController.text,
      'gpsLatitude': _gpsLatitudeController.text,
      'gpsLongitude': _gpsLongitudeController.text,
      'surroundingArea': _selectedSurroundingArea,
      'roadWidth': _roadWidthController.text,
      'roadType': _selectedRoadType,
      'landRate': _landRateController.text,
      'rentAmount': _rentAmountController.text,
      'propertyType': _selectedPropertyType,
      'propertyTypeOther': _propertyTypeIfOthersController.text,
      'occupancyRows': _occupancyRows
          .map(
            (row) => <String, Object?>{
              'floor': row.floorController.text,
              'occupiedBy': row.occupiedBy,
              'details': row.detailsController.text,
            },
          )
          .toList(),
      'buildingRows': _buildingFloorRows
          .map(
            (row) => <String, Object?>{
              'floor': row.floorController.text,
              'roofHeight': row.roofHeightController.text,
              'flooring': row.flooringController.text,
              'yocAge': row.yocAgeController.text,
              'buildingCondition': row.buildingCondition,
              'propertyType': row.propertyType,
              'workCompleted': row.workCompleted,
              'workCompletedCustom': row.workCompletedController.text,
              'area': row.areaController.text,
            },
          )
          .toList(),
      'amenities': _selectedAmenities.toList(),
      'amenityDetails': _amenityDetailsController.text,
      'boundaryRows': _boundaryMeasurementRows
          .map(
            (row) => <String, Object?>{
              'direction': row.directionController.text,
              'measurement': row.measurementController.text,
              'boundary': row.boundaryController.text,
            },
          )
          .toList(),
      'plotArea': _plotAreaController.text,
      'builtUpArea': _builtUpAreaController.text,
      'hasSiteLandPlan': _hasSiteLandPlan,
      'siteLandPlanName': _siteLandPlanName,
      'siteLandPlanPath': _siteLandPlanPath,
      'siteLandPlanStrokes': _serializeStrokes(_siteLandPlanStrokes),
      'hasBuildingPlan': _hasBuildingPlan,
      'buildingPlanName': _buildingPlanName,
      'buildingPlanPath': _buildingPlanPath,
      'buildingPlanStrokes': _serializeStrokes(_buildingPlanStrokes),
      'photoSlots': _inspectionPhotoSlots
          .map(
            (slot) => <String, Object?>{
              'id': slot.id,
              'fileName': slot.fileName,
              'filePath': slot.filePath,
            },
          )
          .toList(),
      'remarks': _remarksIfAnyController.text,
      'propertyObservations': _propertyObservationsController.text,
      'valuationObservations': _valuationObservationsController.text,
      'evidence': _evidenceList
          .map(
            (item) => <String, Object?>{
              'id': item.id,
              'name': item.name,
              'type': item.type,
              'size': item.size,
              'time': item.time,
              'filePath': item.filePath,
            },
          )
          .toList(),
      'voiceNotes': _voiceNotes
          .map(
            (note) => <String, Object?>{
              'id': note.id,
              'title': note.title,
              'fileName': note.fileName,
              'filePath': note.filePath,
              'sizeLabel': note.sizeLabel,
              'durationMs': note.durationMs,
              'recordedAt': note.recordedAt,
              'noiseSuppressed': note.noiseSuppressed,
            },
          )
          .toList(),
    };
  }

  List<Map<String, Object?>> _draftMaps(Object? value) {
    if (value is! List) return [];
    return value.whereType<Map>().map((entry) {
      return entry.map((key, value) => MapEntry(key.toString(), value));
    }).toList();
  }

  String _draftString(
    Map<String, Object?> data,
    String key, [
    String fallback = '',
  ]) {
    final value = data[key];
    return value is String ? value : fallback;
  }

  String? _draftNullableString(Map<String, Object?> data, String key) {
    final value = data[key];
    return value is String ? value : null;
  }

  void _restoreText(
    Map<String, Object?> data,
    String key,
    TextEditingController controller,
  ) {
    final value = data[key];
    if (value is String) controller.text = value;
  }

  List<List<Offset>> _restoreStrokes(Object? value) {
    if (value is! List) return [];
    return value.whereType<List>().map((stroke) {
      return _draftMaps(stroke)
          .map((point) {
            final x = point['x'];
            final y = point['y'];
            if (x is num && y is num) return Offset(x.toDouble(), y.toDouble());
            return null;
          })
          .whereType<Offset>()
          .toList();
    }).toList();
  }

  List<Object?> _serializeStrokes(List<List<Offset>> strokes) {
    return strokes
        .map(
          (stroke) => stroke
              .map((point) => <String, Object?>{'x': point.dx, 'y': point.dy})
              .toList(),
        )
        .toList();
  }

  void _restoreInspectionDraft(Map<String, Object?> draft) {
    _restoreText(draft, 'siteVisitedBy', _siteVisitedByController);
    _restoreText(draft, 'dateTime', _dateTimeController);
    _restoreText(draft, 'bankBranch', _bankBranchController);
    _selectedLoanType = _draftString(draft, 'loanType', _selectedLoanType);
    _restoreText(draft, 'loanAmount', _loanAmountController);
    _restoreText(draft, 'ownerName', _ownerNameController);
    _restoreText(draft, 'phoneAndAddress', _phoneAndAddressController);
    _restoreText(draft, 'personMet', _personMetController);
    _restoreText(
      draft,
      'relationWithApplicant',
      _relationWithApplicantController,
    );
    _restoreText(draft, 'propertyAddress', _propertyAddressController);
    _restoreText(draft, 'gpsLatitude', _gpsLatitudeController);
    _restoreText(draft, 'gpsLongitude', _gpsLongitudeController);
    _selectedSurroundingArea = _draftString(
      draft,
      'surroundingArea',
      _selectedSurroundingArea,
    );
    _restoreText(draft, 'roadWidth', _roadWidthController);
    _selectedRoadType = _draftString(draft, 'roadType', _selectedRoadType);
    _restoreText(draft, 'landRate', _landRateController);
    _restoreText(draft, 'rentAmount', _rentAmountController);
    _selectedPropertyType = _draftString(
      draft,
      'propertyType',
      _selectedPropertyType,
    );
    _restoreText(draft, 'propertyTypeOther', _propertyTypeIfOthersController);

    final occupancyRows = _draftMaps(draft['occupancyRows']);
    if (draft.containsKey('occupancyRows')) {
      for (final row in _occupancyRows) {
        row.dispose();
      }
      _occupancyRows
        ..clear()
        ..addAll(
          occupancyRows.map(
            (row) => _PropertyOccupancyRow(
              floor: _draftString(row, 'floor'),
              occupiedBy: _draftString(row, 'occupiedBy'),
              details: _draftString(row, 'details'),
            ),
          ),
        );
    }

    final buildingRows = _draftMaps(draft['buildingRows']);
    if (draft.containsKey('buildingRows')) {
      for (final row in _buildingFloorRows) {
        row.dispose();
      }
      _buildingFloorRows
        ..clear()
        ..addAll(
          buildingRows.map(
            (row) =>
                _BuildingFloorRow(
                    floor: _draftString(row, 'floor'),
                    roofHeight: _draftString(row, 'roofHeight'),
                    flooring: _draftString(row, 'flooring'),
                    yocAge: _draftString(row, 'yocAge'),
                    workCompleted: _draftString(row, 'workCompleted'),
                    customWorkCompleted: _draftString(
                      row,
                      'workCompletedCustom',
                    ),
                    area: _draftString(row, 'area'),
                  )
                  ..buildingCondition = _draftString(row, 'buildingCondition')
                  ..propertyType = _draftString(row, 'propertyType'),
          ),
        );
    }

    final amenities = draft['amenities'];
    if (amenities is List) {
      _selectedAmenities
        ..clear()
        ..addAll(amenities.whereType<String>());
    }
    _restoreText(draft, 'amenityDetails', _amenityDetailsController);

    final boundaryRows = _draftMaps(draft['boundaryRows']);
    if (draft.containsKey('boundaryRows')) {
      for (final row in _boundaryMeasurementRows) {
        row.dispose();
      }
      _boundaryMeasurementRows
        ..clear()
        ..addAll(
          boundaryRows.map(
            (row) => _BoundaryMeasurementRow(
              direction: _draftString(row, 'direction'),
              measurement: _draftString(row, 'measurement'),
              boundary: _draftString(row, 'boundary'),
            ),
          ),
        );
    }
    _restoreText(draft, 'plotArea', _plotAreaController);
    _restoreText(draft, 'builtUpArea', _builtUpAreaController);

    _hasSiteLandPlan = draft['hasSiteLandPlan'] == true;
    _siteLandPlanName = _draftNullableString(draft, 'siteLandPlanName');
    _siteLandPlanPath = _draftNullableString(draft, 'siteLandPlanPath');
    _siteLandPlanStrokes = _restoreStrokes(draft['siteLandPlanStrokes']);
    _hasBuildingPlan = draft['hasBuildingPlan'] == true;
    _buildingPlanName = _draftNullableString(draft, 'buildingPlanName');
    _buildingPlanPath = _draftNullableString(draft, 'buildingPlanPath');
    _buildingPlanStrokes = _restoreStrokes(draft['buildingPlanStrokes']);

    for (final savedSlot in _draftMaps(draft['photoSlots'])) {
      final id = _draftString(savedSlot, 'id');
      for (final slot in _inspectionPhotoSlots.where((slot) => slot.id == id)) {
        slot.fileName = _draftNullableString(savedSlot, 'fileName');
        slot.filePath = _draftNullableString(savedSlot, 'filePath');
      }
    }
    _restoreText(draft, 'remarks', _remarksIfAnyController);
    _restoreText(
      draft,
      'propertyObservations',
      _propertyObservationsController,
    );
    _restoreText(
      draft,
      'valuationObservations',
      _valuationObservationsController,
    );

    _evidenceList
      ..clear()
      ..addAll(
        _draftMaps(draft['evidence']).map(
          (item) => _EvidenceItem(
            id: _draftString(item, 'id'),
            name: _draftString(item, 'name'),
            type: _draftString(item, 'type'),
            size: _draftString(item, 'size'),
            time: _draftString(item, 'time'),
            filePath: _draftNullableString(item, 'filePath'),
          ),
        ),
      );

    _voiceNotes
      ..clear()
      ..addAll(
        _draftMaps(draft['voiceNotes']).map(
          (note) => VoiceNoteAttachment(
            id: _draftString(note, 'id'),
            title: _draftString(note, 'title', 'Voice Recording'),
            fileName: _draftString(note, 'fileName', 'voice_note.m4a'),
            filePath: _draftNullableString(note, 'filePath'),
            sizeLabel: _draftString(note, 'sizeLabel', '0 KB'),
            durationMs: (note['durationMs'] as num?)?.toInt() ?? 0,
            recordedAt: _draftString(note, 'recordedAt'),
            noiseSuppressed: note['noiseSuppressed'] != false,
          ),
        ),
      );
  }

  void _startEditWindowTimer() {
    _editWindowTimer?.cancel();
    _editWindowTimer = Timer.periodic(const Duration(seconds: 15), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {});
      if (_isFormLocked) {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _editWindowTimer?.cancel();
    _siteVisitedByController.dispose();
    _dateTimeController.dispose();
    _bankBranchController.dispose();
    _loanAmountController.dispose();
    _ownerNameController.dispose();
    _phoneAndAddressController.dispose();
    _personMetController.dispose();
    _relationWithApplicantController.dispose();
    _propertyAddressController.dispose();
    _gpsLatitudeController.dispose();
    _gpsLongitudeController.dispose();

    _roadWidthController.dispose();
    _landRateController.dispose();
    _rentAmountController.dispose();

    _propertyTypeIfOthersController.dispose();
    for (final row in _occupancyRows) {
      row.dispose();
    }

    for (final row in _buildingFloorRows) {
      row.dispose();
    }
    _amenityDetailsController.dispose();

    for (final row in _boundaryMeasurementRows) {
      row.dispose();
    }
    _plotAreaController.dispose();
    _builtUpAreaController.dispose();

    _remarksIfAnyController.dispose();
    _propertyObservationsController.dispose();
    _valuationObservationsController.dispose();
    super.dispose();
  }

  Map<String, dynamic>? _currentGpsPoint() {
    final lat = double.tryParse(_gpsLatitudeController.text.trim());
    final lng = double.tryParse(_gpsLongitudeController.text.trim());
    if (lat == null || lng == null) return null;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
    return {
      'lat': lat,
      'lng': lng,
      'capturedAt': DateTime.now().toUtc().toIso8601String(),
      'source': 'mobile_app',
    };
  }

  Map<String, dynamic> _buildBackendInspectionForm(Map<String, Object?> draft) {
    return {
      'siteVisitedBy': _siteVisitedByController.text.trim(),
      'inspectionDate': _dateTimeController.text.trim(),
      'bankBranch': _bankBranchController.text.trim(),
      'loanType': _selectedLoanType,
      'loanAmount': num.tryParse(_loanAmountController.text.trim()) ??
          _loanAmountController.text.trim(),
      'ownerName': _ownerNameController.text.trim(),
      'ownerPhoneAddress': _phoneAndAddressController.text.trim(),
      'personMet': _personMetController.text.trim(),
      'personMetRelation': _relationWithApplicantController.text.trim(),
      'propertyAddress': _propertyAddressController.text.trim(),
      'gpsLat': double.tryParse(_gpsLatitudeController.text.trim()),
      'gpsLong': double.tryParse(_gpsLongitudeController.text.trim()),
      'surroundings': _selectedSurroundingArea,
      'roadWidth': num.tryParse(_roadWidthController.text.trim()) ??
          _roadWidthController.text.trim(),
      'roadType': _selectedRoadType,
      'marketRateObserved': num.tryParse(_landRateController.text.trim()) ??
          _landRateController.text.trim(),
      'propertyType': _selectedPropertyType,
      'propertyTypeOther': _propertyTypeIfOthersController.text.trim(),
      'occupiedBy': _occupancyRows
          .map(
            (r) => {
              'floor': r.floorController.text,
              'occupant': r.occupiedBy,
              'tenants': r.detailsController.text,
            },
          )
          .toList(),
      'rentAmount': num.tryParse(_rentAmountController.text.trim()) ??
          _rentAmountController.text.trim(),
      'buildingDetails': _buildingFloorRows
          .map(
            (r) => {
              'floor': r.floorController.text,
              'roofHeight': r.roofHeightController.text,
              'flooring': r.flooringController.text,
              'age': r.yocAgeController.text,
              'condition': r.buildingCondition,
              'unitType': r.propertyType,
              'workStatus': r.workCompleted == 'Others'
                  ? r.workCompletedController.text
                  : r.workCompleted,
              'area': r.areaController.text,
            },
          )
          .toList(),
      'amenities': _selectedAmenities.toList(),
      'amenitiesDetails': _amenityDetailsController.text.trim(),
      'boundaries': _boundaryMeasurementRows
          .map(
            (r) => {
              'direction': r.directionController.text,
              'measurement': r.measurementController.text,
              'boundary': r.boundaryController.text,
            },
          )
          .toList(),
      'plotArea': num.tryParse(_plotAreaController.text.trim()) ??
          _plotAreaController.text.trim(),
      'builtUpArea': num.tryParse(_builtUpAreaController.text.trim()) ??
          _builtUpAreaController.text.trim(),
      'remarks': _remarksIfAnyController.text.trim(),
      'observations': _propertyObservationsController.text.trim(),
      'valuationObservations': _valuationObservationsController.text.trim(),
      '_appDraft': draft,
    };
  }

  List<Map<String, dynamic>> _buildRawAttachments() {
    final list = <Map<String, dynamic>>[];
    for (final item in _evidenceList) {
      list.add({
        'id': item.id,
        'name': item.name,
        'category': item.type,
        'type': item.type,
        'sizeLabel': item.size,
        'time': item.time,
        if (item.filePath != null) 'filePath': item.filePath,
      });
    }
    for (final slot in _inspectionPhotoSlots) {
      if (slot.filePath != null && slot.filePath!.isNotEmpty) {
        final alreadyIncluded = list.any((a) => a['filePath'] == slot.filePath);
        if (!alreadyIncluded) {
          list.add({
            'id': slot.id,
            'name': slot.fileName ?? slot.title,
            'category': 'Photo',
            'type': 'Photo',
            'slotId': slot.id,
            'filePath': slot.filePath,
          });
        }
      }
    }
    if (_siteLandPlanPath != null && _siteLandPlanPath!.isNotEmpty) {
      list.add({
        'id': 'site_land_plan',
        'name': _siteLandPlanName ?? 'site_land_plan.jpg',
        'category': 'plan',
        'type': 'SitePlan',
        'filePath': _siteLandPlanPath,
      });
    }
    if (_buildingPlanPath != null && _buildingPlanPath!.isNotEmpty) {
      list.add({
        'id': 'building_plan',
        'name': _buildingPlanName ?? 'building_plan.jpg',
        'category': 'plan',
        'type': 'BuildingPlan',
        'filePath': _buildingPlanPath,
      });
    }
    return list;
  }

  // ---------------------------------------------------------------------------
  // Stage Flow Actions
  // ---------------------------------------------------------------------------
  Future<void> _onStageButtonPressed() async {
    if (_currentStage >= _stages.length - 1 || _isSubmittingOrSaving) return;

    if (_currentStage == 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please review the inspection details below and tap "Submit Inspection Report"',
          ),
          backgroundColor: Color(0xFF1E40AF),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final provider = widget.provider;
    final nextStage = _currentStage + 1;
    final employeeId = provider?.currentUserId ?? 'site_engineer';
    Map<String, dynamic>? gps = _currentGpsPoint();

    // Hook non-blocking live location tracking on Start Visit (1->2) & Arrived (2->3)
    if (nextStage == 2) {
      try {
        final pos = await TrackingManager.instance.onStartVisit(
          context,
          inspectionId: widget.task.id,
          employeeId: employeeId,
          fileNo: widget.task.fileNo,
        );
        if (pos != null) {
          gps = {
            'lat': pos.latitude,
            'lng': pos.longitude,
            if (pos.accuracy != null) 'accuracy': pos.accuracy,
            'capturedAt': pos.capturedAtUtc,
            'source': 'gps',
          };
          if (mounted) {
            _gpsLatitudeController.text = pos.latitude.toStringAsFixed(6);
            _gpsLongitudeController.text = pos.longitude.toStringAsFixed(6);
          }
        }
      } catch (_) {}
    } else if (nextStage == 3) {
      try {
        final arrival = await TrackingManager.instance.onArrived(
          mounted ? context : null,
          inspectionId: widget.task.id,
          employeeId: employeeId,
          propertyLat: widget.task.propertyLat,
          propertyLng: widget.task.propertyLng,
        );
        if (arrival != null && mounted && arrival.distanceMeters != null) {
          _distanceToProperty =
              '${(arrival.distanceMeters! / 1000).toStringAsFixed(2)} km';
        }
        unawaited(
          TrackingManager.instance.onInspectionStarted(
            inspectionId: widget.task.id,
            employeeId: employeeId,
          ),
        );
      } catch (_) {}
    }
    if (!mounted) return;

    if (provider != null && provider.useLiveBackend) {
      setState(() => _isSubmittingOrSaving = true);
      String? error;
      if (nextStage == 1) {
        error = await provider.acceptTaskOnBackend(widget.task.id);
      } else if (nextStage == 2) {
        error = await provider.recordVisitStepOnBackend(
          widget.task.id,
          step: 'started',
          location: gps,
        );
      } else if (nextStage == 3) {
        error = await provider.recordVisitStepOnBackend(
          widget.task.id,
          step: 'arrived',
          location: gps,
        );
      }
      if (!mounted) return;
      setState(() => _isSubmittingOrSaving = false);
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    } else {
      provider?.advanceTaskStage(widget.task.id);
    }

    setState(() {
      _currentStage = nextStage;

      final now = DateTime.now();
      final timeStr =
          '${DateFormatter.format(now)}, ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

      if (_currentStage == 1) {
        _status = 'Accepted';
      } else if (_currentStage == 2) {
        _status = 'In Progress';
        _visitStartedTime = timeStr;
        _startLocation = gps != null
            ? '${gps['lat']}, ${gps['lng']}'
            : '9.939526° N, 78.128819° E (GPS locked)';
      } else if (_currentStage == 3) {
        _status = 'In Progress';
        _arrivedTime = timeStr;
        _arrivalLocation = gps != null
            ? '${gps['lat']}, ${gps['lng']}'
            : widget.task.location;
        _distanceToProperty = '0.0 km (At Site)';
      } else if (_currentStage == 4) {
        _status = 'Completed';
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Stage advanced: ${_stages[_currentStage]}'),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _saveInspectionDraft() async {
    final provider = widget.provider;
    if (provider == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to save draft because the task list is unavailable.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final draft = _captureInspectionDraft();
    setState(() => _isSubmittingOrSaving = true);
    final error = await provider.saveTaskDraftToBackend(
      widget.task.id,
      draft,
      backendForm: _buildBackendInspectionForm(draft),
      rawAttachments: _buildRawAttachments(),
    );
    if (!mounted) return;
    setState(() => _isSubmittingOrSaving = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _isDraft = true;
      _status = 'In Progress';
      _currentStage = _currentStage < 3 ? 3 : _currentStage;
    });
    Navigator.of(context).pop();
  }

  Future<void> _submitInspectionForm() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
        title: Text(
          'Submit inspection report?',
          style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Text(
            'Submitting will mark this inspection as completed. You can still edit the report for 1 hour after submission.',
            style: TextStyle(fontSize: 13.5.sp, height: 1.4),
          ),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('Cancel', style: TextStyle(fontSize: 13.sp)),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            icon: Icon(Icons.send_rounded, size: 18.sp),
            label: Text('Confirm submission', style: TextStyle(fontSize: 13.sp)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final provider = widget.provider;
    if (provider == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to submit because the task list is unavailable.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final completedTime = _completedAt ?? DateTime.now();
    final draft = _captureInspectionDraft();
    setState(() => _isSubmittingOrSaving = true);
    final error = await provider.submitInspectionToBackend(
      widget.task.id,
      backendForm: _buildBackendInspectionForm(draft),
      rawAttachments: _buildRawAttachments(),
      completedAt: completedTime,
      location: _currentGpsPoint(),
    );
    if (!mounted) return;
    setState(() => _isSubmittingOrSaving = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Non-blocking stop of live tracking + offline queue sync
    unawaited(
      TrackingManager.instance.onSubmitted(
        inspectionId: widget.task.id,
        employeeId: provider.currentUserId ?? 'site_engineer',
        reason: 'submitted',
      ),
    );

    if (!mounted) return;
    setState(() {
      _currentStage = 4;
      _status = 'Completed';
      _isDraft = false;
      _completedAt = completedTime;
    });
    Navigator.of(context).pop();
  }

  Future<void> _saveCompletedEdits() async {
    if (_isFormLocked) return;
    final provider = widget.provider;
    if (provider != null && provider.useLiveBackend) {
      final draft = _captureInspectionDraft();
      final error = await provider.submitInspectionToBackend(
        widget.task.id,
        backendForm: _buildBackendInspectionForm(draft),
        rawAttachments: _buildRawAttachments(),
        completedAt: _completedAt ?? DateTime.now(),
        location: _currentGpsPoint(),
      );
      if (!mounted) return;
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '✓ Inspection edits saved ($_remainingEditLabel in edit window)',
        ),
        backgroundColor: AppColors.completedGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Real Device Camera & Gallery Upload Handlers
  // ---------------------------------------------------------------------------
  Future<void> _takePhoto() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (photo != null) {
        final file = File(photo.path);
        final sizeBytes = await file.length();
        final sizeMb = (sizeBytes / (1024 * 1024)).toStringAsFixed(1);
        final now = DateTime.now();
        final timeStr =
            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
        setState(() {
          _evidenceList.add(
            _EvidenceItem(
              id: DateTime.now().microsecondsSinceEpoch.toString(),
              name: photo.name,
              type: 'Photo',
              size: '$sizeMb MB',
              time: timeStr,
              filePath: photo.path,
            ),
          );
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('📷 Photo captured: ${photo.name}'),
              backgroundColor: const Color(0xFF1E40AF),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Camera error: $e')));
      }
    }
  }

  Future<void> _pickGalleryImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (image != null) {
        final file = File(image.path);
        final sizeBytes = await file.length();
        final sizeMb = (sizeBytes / (1024 * 1024)).toStringAsFixed(1);
        final now = DateTime.now();
        final timeStr =
            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
        setState(() {
          _evidenceList.add(
            _EvidenceItem(
              id: DateTime.now().microsecondsSinceEpoch.toString(),
              name: image.name,
              type: 'Photo',
              size: '$sizeMb MB',
              time: timeStr,
              filePath: image.path,
            ),
          );
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('🖼️ Gallery photo selected: ${image.name}'),
              backgroundColor: const Color(0xFF1E40AF),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gallery error: $e')));
      }
    }
  }

  Future<void> _pickMultipleGalleryImages() async {
    try {
      final List<XFile> images = await _picker.pickMultiImage(imageQuality: 85);
      if (images.isNotEmpty) {
        final now = DateTime.now();
        final timeStr =
            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
        for (final img in images) {
          final file = File(img.path);
          final sizeBytes = await file.length();
          final sizeMb = (sizeBytes / (1024 * 1024)).toStringAsFixed(1);
          _evidenceList.add(
            _EvidenceItem(
              id: DateTime.now().microsecondsSinceEpoch.toString(),
              name: img.name,
              type: 'Photo',
              size: '$sizeMb MB',
              time: timeStr,
              filePath: img.path,
            ),
          );
        }
        setState(() {});
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('🖼️ ${images.length} photos added to evidence!'),
              backgroundColor: const Color(0xFF1E40AF),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error selecting images: $e')));
      }
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String _currentClockTime() {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _addPickedMediaFile({
    required String path,
    required String name,
    required String type,
    int? knownBytes,
  }) async {
    final bytes = knownBytes ?? await File(path).length();
    final sizeLabel = _formatFileSize(bytes);
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final clock = _currentClockTime();
    if (!mounted) return;
    setState(() {
      _evidenceList.add(
        _EvidenceItem(
          id: id,
          name: name,
          type: type,
          size: sizeLabel,
          time: clock,
          filePath: path,
        ),
      );
      if (type == 'Audio') {
        _voiceNotes.add(
          VoiceNoteAttachment(
            id: id,
            title: name,
            fileName: name,
            filePath: path,
            sizeLabel: sizeLabel,
            durationMs: 0,
            recordedAt: clock,
            noiseSuppressed: false,
          ),
        );
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✓ $type attached: $name ($sizeLabel)'),
        backgroundColor: const Color(0xFF1E40AF),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _onVoiceRecorded(VoiceNoteAttachment note) {
    setState(() {
      _voiceNotes.add(note);
      _evidenceList.add(
        _EvidenceItem(
          id: note.id,
          name: '${note.title} (${note.fileName})',
          type: 'Audio',
          size: note.sizeLabel,
          time: note.recordedAt,
          filePath: note.filePath,
        ),
      );
    });
  }

  void _onDeleteVoiceNote(String id) {
    setState(() {
      _voiceNotes.removeWhere((n) => n.id == id);
      _evidenceList.removeWhere((e) => e.id == id);
    });
  }

  Future<void> _recordVideo() async {
    try {
      final XFile? video = await _picker.pickVideo(
        source: ImageSource.camera,
        maxDuration: const Duration(minutes: 5),
      );
      if (video != null) {
        await _addPickedMediaFile(
          path: video.path,
          name: video.name,
          type: 'Video',
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Video camera error: $e')));
      }
    }
  }

  Future<void> _pickVideoFromGallery() async {
    try {
      final XFile? video = await _picker.pickVideo(source: ImageSource.gallery);
      if (video != null) {
        await _addPickedMediaFile(
          path: video.path,
          name: video.name,
          type: 'Video',
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Video gallery error: $e')));
      }
    }
  }

  Future<void> _pickAudioFile() async {
    try {
      final result = await _mediaChannel.invokeMapMethod<String, dynamic>(
        'pickFile',
        {
          'mimeType': 'audio/*',
          'extraMimeTypes': [
            'audio/mpeg',
            'audio/mp4',
            'audio/aac',
            'audio/wav',
            'audio/ogg',
            'audio/amr',
            'audio/flac',
            'audio/*',
          ],
        },
      );
      if (result != null && result['path'] != null) {
        await _addPickedMediaFile(
          path: result['path'].toString(),
          name: (result['name'] ?? 'audio_clip').toString(),
          type: 'Audio',
          knownBytes: (result['size'] as num?)?.toInt(),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Audio picker error: $e')));
      }
    }
  }

  Future<void> _pickDocumentFile({String category = _propertyDocType}) async {
    try {
      final result = await _mediaChannel.invokeMapMethod<String, dynamic>(
        'pickFile',
        {
          'mimeType': '*/*',
          'extraMimeTypes': [
            'application/pdf',
            'application/msword',
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
            'image/*',
          ],
        },
      );
      if (result != null && result['path'] != null) {
        final fallbackName = _isSupportingDocumentType(category)
            ? 'supporting_document'
            : 'property_document';
        await _addPickedMediaFile(
          path: result['path'].toString(),
          name: (result['name'] ?? fallbackName).toString(),
          type: category,
          knownBytes: (result['size'] as num?)?.toInt(),
        );
      }
    } catch (_) {
      await _pickDocumentFromImageSource(
        source: ImageSource.gallery,
        category: category,
      );
    }
  }

  Future<void> _pickDocumentFromImageSource({
    required ImageSource source,
    required String category,
  }) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (image != null) {
        await _addPickedMediaFile(
          path: image.path,
          name: image.name,
          type: category,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Document selection error: $e')),
        );
      }
    }
  }

  void _showDocumentUploadSheet({required String category}) {
    final isSupporting = _isSupportingDocumentType(category);
    final accentColor =
        isSupporting ? const Color(0xFF0D9488) : const Color(0xFF1E40AF);
    final title = isSupporting
        ? 'Upload Supporting Documents'
        : 'Upload Property Documents';
    final subtitle = isSupporting
        ? 'ID proof, NOC, utility bills, comparable & other files'
        : 'Sale deed, EC, Patta, tax receipt, approval plan or diagram';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: 0.75.sh),
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 18.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 4.h),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12.sp, color: Colors.grey),
                ),
                SizedBox(height: 14.h),
                ListTile(
                  leading: Icon(
                    Icons.upload_file_rounded,
                    color: accentColor,
                    size: 22.sp,
                  ),
                  title: Text(
                    'Choose PDF, Word or File',
                    style: TextStyle(fontSize: 14.sp),
                  ),
                  subtitle: Text(
                    'Browse PDF, DOC, DOCX or image files on device',
                    style: TextStyle(fontSize: 11.sp),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickDocumentFile(category: category);
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.document_scanner_outlined,
                    color: const Color(0xFF1E40AF),
                    size: 22.sp,
                  ),
                  title: Text(
                    'Capture Document Photo (Camera)',
                    style: TextStyle(fontSize: 14.sp),
                  ),
                  subtitle: Text(
                    'Take a clear photo of physical document pages',
                    style: TextStyle(fontSize: 11.sp),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickDocumentFromImageSource(
                      source: ImageSource.camera,
                      category: category,
                    );
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.photo_library_outlined,
                    color: const Color(0xFF0D9488),
                    size: 22.sp,
                  ),
                  title: Text(
                    'Pick Scanned Image from Gallery',
                    style: TextStyle(fontSize: 14.sp),
                  ),
                  subtitle: Text(
                    'Attach scanned document image from gallery',
                    style: TextStyle(fontSize: 11.sp),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickDocumentFromImageSource(
                      source: ImageSource.gallery,
                      category: category,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Inspection Photo Slot Handlers (Image 4 exact)
  // ---------------------------------------------------------------------------
  Future<void> _takeInspectionPhoto(_InspectionPhotoSlot slot) async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (photo != null) {
        final file = File(photo.path);
        final sizeBytes = await file.length();
        final sizeMb = (sizeBytes / (1024 * 1024)).toStringAsFixed(1);
        final now = DateTime.now();
        final timeStr =
            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
        setState(() {
          slot.filePath = photo.path;
          slot.fileName = photo.name;
          _evidenceList.add(
            _EvidenceItem(
              id: DateTime.now().microsecondsSinceEpoch.toString(),
              name: '${slot.title}: ${photo.name}',
              type: 'Photo',
              size: '$sizeMb MB',
              time: timeStr,
              filePath: photo.path,
            ),
          );
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('📷 Captured photo for ${slot.title}'),
              backgroundColor: const Color(0xFF1E40AF),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Camera error: $e')));
      }
    }
  }

  Future<void> _pickInspectionPhotoFromGallery(
    _InspectionPhotoSlot slot,
  ) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (image != null) {
        final file = File(image.path);
        final sizeBytes = await file.length();
        final sizeMb = (sizeBytes / (1024 * 1024)).toStringAsFixed(1);
        final now = DateTime.now();
        final timeStr =
            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
        setState(() {
          slot.filePath = image.path;
          slot.fileName = image.name;
          _evidenceList.add(
            _EvidenceItem(
              id: DateTime.now().microsecondsSinceEpoch.toString(),
              name: '${slot.title}: ${image.name}',
              type: 'Photo',
              size: '$sizeMb MB',
              time: timeStr,
              filePath: image.path,
            ),
          );
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('🖼️ Attached image for ${slot.title}'),
              backgroundColor: const Color(0xFF1E40AF),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gallery error: $e')));
      }
    }
  }

  Widget _buildInspectionPhotoCard(_InspectionPhotoSlot slot, bool isDark) {
    final hasPhoto = slot.filePath != null && File(slot.filePath!).existsSync();
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(
          color: hasPhoto
              ? const Color(0xFF86EFAC)
              : (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
          width: hasPhoto ? 1.4 : 1.0,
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
                  slot.title,
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1E40AF),
                  ),
                ),
              ),
              SizedBox(width: 6.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: hasPhoto
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(6.r),
                ),
                child: Text(
                  hasPhoto ? 'Photo Uploaded' : 'Pending Photo',
                  style: TextStyle(
                    fontSize: 10.sp,
                    fontWeight: FontWeight.bold,
                    color: hasPhoto
                        ? const Color(0xFF15803D)
                        : const Color(0xFFDC2626),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 3.h),
          Text(
            slot.subtitle,
            style: TextStyle(
              fontSize: 10.5.sp,
              color: isDark ? Colors.grey[400] : const Color(0xFF64748B),
              fontStyle: FontStyle.italic,
            ),
          ),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: _isFormLocked
                    ? null
                    : () => _takeInspectionPhoto(slot),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E40AF),
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 8.h,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
                icon: Icon(Icons.camera_alt_outlined, size: 15.sp),
                label: Text(
                  hasPhoto ? 'Retake Photo' : 'Take Photo',
                  style: TextStyle(fontSize: 11.5.sp),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _isFormLocked
                    ? null
                    : () => _pickInspectionPhotoFromGallery(slot),
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 8.h,
                  ),
                  side: BorderSide(
                    color: _isFormLocked
                        ? const Color(0xFFCBD5E1)
                        : const Color(0xFF64748B),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
                icon: Icon(
                  Icons.photo_library_outlined,
                  size: 15.sp,
                  color: _isFormLocked
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                ),
                label: Text(
                  hasPhoto ? 'Change Photo' : 'Open Gallery',
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    color: _isFormLocked
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                ),
              ),
              if (hasPhoto)
                IconButton(
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 18.sp,
                    color: _isFormLocked ? Colors.grey : Colors.redAccent,
                  ),
                  onPressed: _isFormLocked
                      ? null
                      : () {
                          setState(() {
                            slot.filePath = null;
                            slot.fileName = null;
                          });
                        },
                  tooltip: 'Remove photo',
                ),
            ],
          ),
          if (hasPhoto) ...[
            SizedBox(height: 10.h),
            GestureDetector(
              onTap: () => _showImagePreviewDialog(slot.filePath!, slot.title),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8.r),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Image.file(
                      File(slot.filePath!),
                      height: 140.h,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                    Positioned(
                      bottom: 6.h,
                      right: 6.w,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6.w,
                          vertical: 2.h,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x99000000),
                          borderRadius: BorderRadius.circular(4.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.zoom_in, color: Colors.white, size: 12.sp),
                            SizedBox(width: 3.w),
                            Text(
                              'Tap to Preview',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10.sp,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              '✓ ${slot.fileName ?? "Photo attached"}',
              style: TextStyle(
                fontSize: 10.5.sp,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF15803D),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _pickPlanDiagram({required bool isBuildingPlan}) async {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 20.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Upload ${isBuildingPlan ? "Building" : "Site / Land"} Plan Diagram',
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 12.h),
              ListTile(
                leading: Container(
                  padding: EdgeInsets.all(8.r),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Icon(
                    Icons.camera_alt_outlined,
                    color: const Color(0xFF1E40AF),
                    size: 22.sp,
                  ),
                ),
                title: Text('Capture with Camera', style: TextStyle(fontSize: 14.sp)),
                subtitle: Text(
                  'Take a photo of physical blueprint or plan sheet',
                  style: TextStyle(fontSize: 11.sp),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickPlanDiagramFromSource(
                    isBuildingPlan: isBuildingPlan,
                    source: ImageSource.camera,
                  );
                },
              ),
              ListTile(
                leading: Container(
                  padding: EdgeInsets.all(8.r),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Icon(
                    Icons.photo_library_outlined,
                    color: const Color(0xFF1E40AF),
                    size: 22.sp,
                  ),
                ),
                title: Text('Choose from Gallery', style: TextStyle(fontSize: 14.sp)),
                subtitle: Text(
                  'Pick diagram or CAD export image from device',
                  style: TextStyle(fontSize: 11.sp),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickPlanDiagramFromSource(
                    isBuildingPlan: isBuildingPlan,
                    source: ImageSource.gallery,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickPlanDiagramFromSource({
    required bool isBuildingPlan,
    required ImageSource source,
  }) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 90,
      );
      if (image != null) {
        setState(() {
          if (isBuildingPlan) {
            _hasBuildingPlan = true;
            _buildingPlanName = image.name;
            _buildingPlanPath = image.path;
          } else {
            _hasSiteLandPlan = true;
            _siteLandPlanName = image.name;
            _siteLandPlanPath = image.path;
          }
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '📤 ${isBuildingPlan ? "Building" : "Site"} diagram attached: ${image.name}',
              ),
              backgroundColor: const Color(0xFF1E40AF),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error picking diagram: $e')));
      }
    }
  }

  void _showImagePreviewDialog(String filePath, String title) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 20.h),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBar(
                title: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14.sp),
                ),
                elevation: 0,
                backgroundColor: const Color(0xFF1E40AF),
                foregroundColor: Colors.white,
                automaticallyImplyLeading: false,
                actions: [
                  IconButton(
                    icon: Icon(Icons.close, size: 22.sp),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: 0.65.sh),
                child: Image.file(
                  File(filePath),
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Padding(
                    padding: EdgeInsets.all(20.r),
                    child: Text(
                      'Unable to preview image file',
                      style: TextStyle(fontSize: 13.sp),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMediaInfoDialog(_EvidenceItem item) {
    final isVideo = item.type == 'Video';
    final isAudio = item.type == 'Audio';
    final isSupportingDoc = _isSupportingDocumentType(item.type);
    final iconColor = isSupportingDoc
        ? const Color(0xFF0D9488)
        : const Color(0xFF1E40AF);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
        title: Row(
          children: [
            Icon(
              isVideo
                  ? Icons.videocam_rounded
                  : (isAudio
                        ? Icons.audiotrack_rounded
                        : (isSupportingDoc
                              ? Icons.folder_shared_rounded
                              : Icons.description_rounded)),
              color: iconColor,
              size: 22.sp,
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                '${item.type} Evidence',
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 8.h),
              Text(
                'Type: ${item.type} · Size: ${item.size} · Attached at ${item.time}',
                style: TextStyle(fontSize: 12.sp, color: Colors.grey),
              ),
              if (item.filePath != null) ...[
                SizedBox(height: 10.h),
                Container(
                  padding: EdgeInsets.all(10.r),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    'Saved on device:\n${item.filePath}',
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: const Color(0xFF334155),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E40AF),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Close', style: TextStyle(fontSize: 13.sp)),
          ),
        ],
      ),
    );
  }

  void _showUploadEvidenceModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: 0.85.sh),
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 18.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Upload Evidence',
                  style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 4.h),
                Text(
                  'Capture photos, record or pick videos, upload audio notes or property documents',
                  style: TextStyle(fontSize: 12.sp, color: Colors.grey),
                ),
                SizedBox(height: 14.h),
                ListTile(
                  leading: Icon(
                    Icons.camera_alt_outlined,
                    color: const Color(0xFF1E40AF),
                    size: 22.sp,
                  ),
                  title: Text('Take Photo with Camera (Geo-tagged)', style: TextStyle(fontSize: 14.sp)),
                  subtitle: Text(
                    'Captures real photo using device camera',
                    style: TextStyle(fontSize: 11.sp),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _takePhoto();
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.photo_library_outlined,
                    color: const Color(0xFF0D9488),
                    size: 22.sp,
                  ),
                  title: Text('Choose from Gallery', style: TextStyle(fontSize: 14.sp)),
                  subtitle: Text(
                    'Pick photo from device photo gallery',
                    style: TextStyle(fontSize: 11.sp),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickGalleryImage();
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.photo_size_select_actual_outlined,
                    color: const Color(0xFF8B5CF6),
                    size: 22.sp,
                  ),
                  title: Text('Pick Multiple Photos from Gallery', style: TextStyle(fontSize: 14.sp)),
                  subtitle: Text(
                    'Select multiple inspection photos at once',
                    style: TextStyle(fontSize: 11.sp),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickMultipleGalleryImages();
                  },
                ),
                Divider(height: 12.h),
                ListTile(
                  leading: Icon(
                    Icons.videocam_outlined,
                    color: const Color(0xFFDC2626),
                    size: 22.sp,
                  ),
                  title: Text('Record Video with Camera', style: TextStyle(fontSize: 14.sp)),
                  subtitle: Text(
                    'Capture site walkthrough video using camera',
                    style: TextStyle(fontSize: 11.sp),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _recordVideo();
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.video_library_outlined,
                    color: const Color(0xFFEA580C),
                    size: 22.sp,
                  ),
                  title: Text('Upload Video from Gallery', style: TextStyle(fontSize: 14.sp)),
                  subtitle: Text(
                    'Select MP4 / video file from your device',
                    style: TextStyle(fontSize: 11.sp),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickVideoFromGallery();
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.audiotrack_rounded,
                    color: const Color(0xFF0891B2),
                    size: 22.sp,
                  ),
                  title: Text('Upload Audio / Voice Note', style: TextStyle(fontSize: 14.sp)),
                  subtitle: Text(
                    'Select MP3, M4A, WAV or recorded audio file',
                    style: TextStyle(fontSize: 11.sp),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickAudioFile();
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.description_outlined,
                    color: const Color(0xFF1E40AF),
                    size: 22.sp,
                  ),
                  title: Text(
                    'Upload Property Document',
                    style: TextStyle(fontSize: 14.sp),
                  ),
                  subtitle: Text(
                    'Sale deed, EC, Patta, tax receipt or approval plan',
                    style: TextStyle(fontSize: 11.sp),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickDocumentFile(category: _propertyDocType);
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.folder_shared_outlined,
                    color: const Color(0xFF0D9488),
                    size: 22.sp,
                  ),
                  title: Text(
                    'Upload Supporting Document',
                    style: TextStyle(fontSize: 14.sp),
                  ),
                  subtitle: Text(
                    'ID proof, NOC, utility bills or supporting files',
                    style: TextStyle(fontSize: 11.sp),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickDocumentFile(category: _supportingDocType);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSketchDialog({required bool isBuildingPlan}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _SketchCanvasDialog(
        isBuildingPlan: isBuildingPlan,
        initialStrokes: isBuildingPlan
            ? _buildingPlanStrokes
            : _siteLandPlanStrokes,
        onSaved: (strokes, description) {
          setState(() {
            if (isBuildingPlan) {
              _hasBuildingPlan = true;
              _buildingPlanStrokes = strokes;
              _buildingPlanPath = null;
              _buildingPlanName = description;
            } else {
              _hasSiteLandPlan = true;
              _siteLandPlanStrokes = strokes;
              _siteLandPlanPath = null;
              _siteLandPlanName = description;
            }
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '✓ ${isBuildingPlan ? "Building" : "Site"} plan sketch saved!',
                ),
                backgroundColor: const Color(0xFF1E40AF),
              ),
            );
          }
        },
      ),
    );
  }

  String _getButtonLabel() {
    switch (_currentStage) {
      case 0:
        return 'Accept Task';
      case 1:
        return 'Start Visit (capture location)';
      case 2:
        return 'Mark Arrived (capture location)';
      case 3:
        return 'Site Inspection in Progress (Stage 4/5)';
      case 4:
        return '✓ Inspection Submitted & Approved';
      default:
        return 'Complete';
    }
  }

  IconData _getButtonIcon() {
    switch (_currentStage) {
      case 0:
        return Icons.check_circle_outline;
      case 1:
        return Icons.directions_car_outlined;
      case 2:
        return Icons.location_on_outlined;
      case 3:
        return Icons.assignment_outlined;
      case 4:
        return Icons.verified_rounded;
      default:
        return Icons.check;
    }
  }

  Color _getStatusTextColor(String status) {
    switch (status) {
      case 'New':
        return AppColors.newBlue;
      case 'Accepted':
        return AppColors.acceptedTeal;
      case 'In Progress':
        return AppColors.newBlue;
      case 'Rework':
        return AppColors.reworkRed;
      case 'Completed':
        return AppColors.completedGreen;
      default:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkScaffold
          : AppColors.scaffoldBackground,
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1E3A8A), Color(0xFF1E40AF), Color(0xFF2563EB)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18.sp),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Inspection Tracking · ${widget.task.fileNo}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.bold),
            ),
            Text(
              widget.task.propertyName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.sp, color: const Color(0xCCFFFFFF)),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 14.w),
            child: Center(
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 10.w,
                  vertical: 4.h,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(
                    color: _status == 'In Progress'
                        ? AntColors.primaryBorder
                        : (_status == 'Completed'
                              ? AntColors.successBorder
                              : AntColors.border),
                    width: 1,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color.fromRGBO(0, 0, 0, 0.08),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_status == 'In Progress') ...[
                      const AntPulseDot(size: 6, color: AntColors.primary),
                      SizedBox(width: 5.w),
                    ] else if (_status == 'Completed') ...[
                      Icon(
                        Icons.check_circle_rounded,
                        size: 12.sp,
                        color: AntColors.success,
                      ),
                      SizedBox(width: 4.w),
                    ],
                    Text(
                      _status,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.bold,
                        color: _getStatusTextColor(_status),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TrackingStatusBanner(inspectionId: widget.task.id),
              // 5-Stage Stepper View
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 12.w,
                  vertical: 14.h,
                ),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : Colors.white,
                  borderRadius: BorderRadius.circular(18.r),
                  border: Border.all(
                    color: isDark
                        ? const Color.fromRGBO(255, 255, 255, 0.08)
                        : const Color(0xFFE2E8F0),
                  ),
                  boxShadow: isDark
                      ? []
                      : const [
                          BoxShadow(
                            color: Color.fromRGBO(15, 23, 42, 0.03),
                            blurRadius: 10,
                            offset: Offset(0, 3),
                          ),
                        ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(left: 4.w, bottom: 12.h),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Site Inspection Tracking',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w800,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          if (_isDraft)
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 9.w,
                                vertical: 4.h,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF78350F)
                                          .withValues(alpha: 0.3)
                                    : const Color(0xFFFFFBEB),
                                borderRadius: BorderRadius.circular(12.r),
                                border: Border.all(
                                  color: isDark
                                      ? const Color(0xFFF59E0B)
                                            .withValues(alpha: 0.5)
                                      : const Color(0xFFFCD34D),
                                ),
                              ),
                              child: Text(
                                'Draft',
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? const Color(0xFFFBBF24)
                                      : const Color(0xFFB45309),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    _buildStepper(isDark),
                  ],
                ),
              ),
              SizedBox(height: 16.h),

              // Dynamic Stage Action Button
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: 48.h),
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _currentStage >= 4
                        ? AppColors.completedGreen
                        : const Color(0xFF1E40AF),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  onPressed: _currentStage >= 4 ? null : _onStageButtonPressed,
                  icon: Icon(_getButtonIcon(), size: 20.sp),
                  label: Text(
                    _getButtonLabel(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 16.h),

            // Accordion 1: Assignment & property details
            _buildAccordionCard(
              title: 'Assignment & property details',
              isExpanded: _isAssignmentExpanded,
              isDark: isDark,
              onToggle: () => setState(
                () => _isAssignmentExpanded = !_isAssignmentExpanded,
              ),
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildPropertyDetailRow(
                    'File number :',
                    widget.task.fileNo,
                    isDark,
                  ),
                  _buildPropertyDetailRow(
                    'Client :',
                    '${widget.task.customerName} · ${widget.task.customerPhone}',
                    isDark,
                  ),
                  _buildPropertyDetailRow(
                    'Client address :',
                    widget.task.fullAddress.isNotEmpty
                        ? widget.task.fullAddress
                        : 'Kumaran Nagar, Plot 14, Tiruppur - 641604, TN',
                    isDark,
                  ),
                  _buildPropertyDetailRow(
                    'Bank :',
                    widget.task.bankName,
                    isDark,
                  ),
                  _buildPropertyDetailRow(
                    'Type of loan :',
                    widget.task.loanType,
                    isDark,
                  ),
                  _buildPropertyDetailRow(
                    'Report type :',
                    widget.task.reportType,
                    isDark,
                  ),
                  _buildPropertyDetailRow(
                    'Property :',
                    widget.task.propertyDescription.isNotEmpty
                        ? widget.task.propertyDescription
                        : '${widget.task.propertyName} — Residential House, 2400 sq.ft',
                    isDark,
                  ),
                  _buildPropertyDetailRow(
                    'Location :',
                    widget.task.fullAddress.isNotEmpty
                        ? widget.task.fullAddress
                        : widget.task.location,
                    isDark,
                    actionText: 'Open in maps',
                    onAction: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Opening location in maps...'),
                        ),
                      );
                    },
                  ),
                  _buildPropertyDetailRow(
                    'Site visit date :',
                    widget.task.date,
                    isDark,
                  ),
                  _buildPropertyDetailRow(
                    'Instructions :',
                    widget.task.instructions,
                    isDark,
                  ),
                ],
              ),
            ),
            SizedBox(height: 14.h),

            // Accordion 2: Related documents (live or demo office documents)
            _buildAccordionCard(
              title:
                  'Related documents (${(widget.provider?.useLiveBackend == true) ? _relatedDocuments.length : (_relatedDocuments.isNotEmpty ? _relatedDocuments.length : 2)})',
              isExpanded: _isDocumentsExpanded,
              isDark: isDark,
              onToggle: () =>
                  setState(() => _isDocumentsExpanded = !_isDocumentsExpanded),
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_relatedDocuments.isNotEmpty)
                    ..._relatedDocuments.map(
                      (doc) => Padding(
                        padding: EdgeInsets.only(bottom: 10.h),
                        child: _buildDocumentItem(
                          doc.name,
                          doc.category,
                          isDark,
                        ),
                      ),
                    )
                  else if (widget.provider?.useLiveBackend == true)
                    Text(
                      'No office documents attached to this file yet.',
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: isDark ? Colors.grey[400] : AppColors.textMuted,
                      ),
                    )
                  else ...[
                    _buildDocumentItem('sale_deed.pdf', 'ownership', isDark),
                    SizedBox(height: 10.h),
                    _buildDocumentItem('patta_chitta.pdf', 'ownership', isDark),
                    SizedBox(height: 12.h),
                    Text(
                      'Document files are held by the office (no server storage in the demo).',
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: isDark ? Colors.grey[500] : AppColors.textMuted,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (_reworkNotes.isNotEmpty) ...[
              SizedBox(height: 14.h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(12.r),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: const Color(0xFFFCA5A5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Site Rework Required',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.reworkRed,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    ..._reworkNotes.map(
                      (note) => Text(
                        '• $note',
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: const Color(0xFF7F1D1D),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            SizedBox(height: 14.h),

            // Accordion 3: GPS & visit log
            _buildAccordionCard(
              title: 'GPS & visit log',
              isExpanded: _isGpsExpanded,
              isDark: isDark,
              onToggle: () => setState(() => _isGpsExpanded = !_isGpsExpanded),
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildPropertyDetailRow(
                    'Ride started :',
                    _visitStartedTime ?? '—',
                    isDark,
                  ),
                  _buildPropertyDetailRow(
                    'Start location :',
                    _startLocation ?? '—',
                    isDark,
                  ),
                  _buildPropertyDetailRow(
                    'Arrived :',
                    _arrivedTime ?? '—',
                    isDark,
                  ),
                  _buildPropertyDetailRow(
                    'Arrival location :',
                    _arrivalLocation ?? '—',
                    isDark,
                  ),
                  _buildPropertyDetailRow(
                    'Distance to property :',
                    _distanceToProperty ?? '—',
                    isDark,
                  ),
                ],
              ),
            ),
            SizedBox(height: 18.h),

            // =================================================================
            // ONLY SHOWN IN STAGES 4 AND 5: EXACT SITE INSPECTION FORM
            // =================================================================
            if (_currentStage >= 3) ...[
              Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(
                    color: _currentStage >= 4
                        ? (_isFormLocked
                              ? AppColors.completedGreen.withValues(alpha: 0.3)
                              : const Color(0xFFD97706).withValues(alpha: 0.45))
                        : const Color(0xFF1E40AF).withValues(alpha: 0.25),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Form Header Banner
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 14.h,
                      ),
                      decoration: BoxDecoration(
                        color: _currentStage >= 4
                            ? (_isFormLocked
                                  ? (isDark
                                        ? const Color(0xFF064E3B)
                                              .withValues(alpha: 0.4)
                                        : const Color(0xFFDCFCE7))
                                  : (isDark
                                        ? const Color(0xFF78350F)
                                              .withValues(alpha: 0.35)
                                        : const Color(0xFFFEF3C7)))
                            : (isDark
                                  ? const Color(0xFF1E3A8A)
                                        .withValues(alpha: 0.35)
                                  : const Color(0xFFEFF6FF)),
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(15.r),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _currentStage >= 4
                                ? (_isFormLocked
                                      ? Icons.verified_rounded
                                      : Icons.edit_note_rounded)
                                : Icons.assignment_outlined,
                            color: _currentStage >= 4
                                ? (_isFormLocked
                                      ? AppColors.completedGreen
                                      : const Color(0xFFB45309))
                                : const Color(0xFF1E40AF),
                            size: 22.sp,
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              'Site Inspection Form',
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.bold,
                                color: _currentStage >= 4
                                    ? (_isFormLocked
                                          ? AppColors.completedGreen
                                          : (isDark
                                                ? const Color(0xFFFBBF24)
                                                : const Color(0xFFB45309)))
                                    : const Color(0xFF1E40AF),
                              ),
                            ),
                          ),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 3.h,
                            ),
                            decoration: BoxDecoration(
                              color: _currentStage >= 4
                                  ? (_isFormLocked
                                        ? AppColors.completedGreen
                                        : const Color(0xFFD97706))
                                  : const Color(0xFF1E40AF),
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            child: Text(
                              _currentStage >= 4
                                  ? (_isFormLocked ? 'LOCKED' : 'EDIT WINDOW')
                                  : 'STAGE 4/5',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_currentStage >= 4)
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 10.h,
                        ),
                        decoration: BoxDecoration(
                          color: _isFormLocked
                              ? (isDark
                                    ? const Color(0xFF064E3B)
                                          .withValues(alpha: 0.25)
                                    : const Color(0xFFF0FDF4))
                              : (isDark
                                    ? const Color(0xFF78350F)
                                          .withValues(alpha: 0.2)
                                    : const Color(0xFFFFFBEB)),
                          border: Border(
                            bottom: BorderSide(
                              color: _isFormLocked
                                  ? AppColors.completedGreen.withValues(
                                      alpha: 0.2,
                                    )
                                  : const Color(0xFFF59E0B)
                                        .withValues(alpha: 0.3),
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _isFormLocked
                                  ? Icons.lock_outline_rounded
                                  : Icons.timer_outlined,
                              size: 16.sp,
                              color: _isFormLocked
                                  ? AppColors.completedGreen
                                  : (isDark
                                        ? const Color(0xFFFBBF24)
                                        : const Color(0xFFB45309)),
                            ),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: Text(
                                _isFormLocked
                                    ? 'Completed section locked · 1-hour edit window ended'
                                    : 'Completed section editable for 1 hr · $_remainingEditLabel',
                                style: TextStyle(
                                  fontSize: 11.5.sp,
                                  fontWeight: FontWeight.w600,
                                  color: _isFormLocked
                                      ? (isDark
                                            ? const Color(0xFF6EE7B7)
                                            : const Color(0xFF15803D))
                                      : (isDark
                                            ? const Color(0xFFFDE68A)
                                            : const Color(0xFF92400E)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    Padding(
                      padding: EdgeInsets.all(16.r),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ---------------------------------------------------
                          // I. General Information
                          // ---------------------------------------------------
                          _buildSectionTitle('I. General Information', isDark),
                          SizedBox(height: 12.h),

                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _buildFormTextField(
                                  '1. Site Visited By',
                                  _siteVisitedByController,
                                  isDark,
                                ),
                              ),
                              SizedBox(width: 10.w),
                              Expanded(
                                child: _buildFormTextField(
                                  '* 2. Date & Time',
                                  _dateTimeController,
                                  isDark,
                                  suffixIcon: Icons.calendar_month_outlined,
                                  onSuffixTap: _isFormLocked
                                      ? null
                                      : () async {
                                          final pickedDate =
                                              await showDatePicker(
                                                context: context,
                                                initialDate: DateTime.now(),
                                                firstDate: DateTime(2020),
                                                lastDate: DateTime(2030),
                                              );
                                          if (pickedDate == null ||
                                              !context.mounted) {
                                            return;
                                          }
                                          final pickedTime =
                                              await showTimePicker(
                                                context: context,
                                                initialTime: TimeOfDay.now(),
                                              );
                                          if (pickedTime == null || !mounted) {
                                            return;
                                          }
                                          final hour =
                                              pickedTime.hourOfPeriod == 0
                                              ? 12
                                              : pickedTime.hourOfPeriod;
                                          final minute = pickedTime.minute
                                              .toString()
                                              .padLeft(2, '0');
                                          final period =
                                              pickedTime.period == DayPeriod.am
                                              ? 'AM'
                                              : 'PM';
                                          setState(() {
                                            _dateTimeController.text =
                                                '${DateFormatter.format(pickedDate)} $hour:$minute $period';
                                          });
                                        },
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 12.h),

                          _buildFormTextField(
                            '3. Bank & Branch',
                            _bankBranchController,
                            isDark,
                          ),
                          SizedBox(height: 12.h),

                          _buildFieldLabel('4. Type of Loan', isDark),
                          SizedBox(height: 6.h),
                          Wrap(
                            spacing: 8.w,
                            runSpacing: 6.h,
                            children: _loanTypeOptions.map((type) {
                              final isSelected = _selectedLoanType == type;
                              return ChoiceChip(
                                label: Text(
                                  type,
                                  style: TextStyle(fontSize: 11.5.sp),
                                ),
                                selected: isSelected,
                                onSelected: _isFormLocked
                                    ? null
                                    : (val) {
                                        if (val) {
                                          setState(
                                            () => _selectedLoanType = type,
                                          );
                                        }
                                      },
                                selectedColor: const Color(0xFF1E40AF),
                                labelStyle: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : (isDark
                                            ? Colors.white70
                                            : const Color(0xFF334155)),
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              );
                            }).toList(),
                          ),
                          SizedBox(height: 12.h),

                          Row(
                            children: [
                              Expanded(
                                child: _buildFormTextField(
                                  '5. Loan Amount (₹)',
                                  _loanAmountController,
                                  isDark,
                                  placeholder: 'e.g. 2500000',
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                              SizedBox(width: 10.w),
                              Expanded(
                                child: _buildFormTextField(
                                  '* 6. Name of the Owner',
                                  _ownerNameController,
                                  isDark,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 12.h),

                          _buildFormTextField(
                            '7. Phone Number & Owner\'s Residential Address',
                            _phoneAndAddressController,
                            isDark,
                            maxLines: 2,
                          ),
                          SizedBox(height: 12.h),

                          Row(
                            children: [
                              Expanded(
                                child: _buildFormTextField(
                                  '* 8. Person Met at Site',
                                  _personMetController,
                                  isDark,
                                  placeholder: 'e.g. Owner / Tenant / Wife',
                                ),
                              ),
                              SizedBox(width: 10.w),
                              Expanded(
                                child: _buildFormTextField(
                                  '9. Relation with Owner/Applicant',
                                  _relationWithApplicantController,
                                  isDark,
                                  placeholder: 'e.g. Self / Spouse / Father',
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 12.h),

                          _buildFormTextField(
                            '10. Property Address',
                            _propertyAddressController,
                            isDark,
                            maxLines: 2,
                          ),
                          SizedBox(height: 12.h),

                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: _buildFormTextField(
                                  'GPS — Latitude',
                                  _gpsLatitudeController,
                                  isDark,
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Expanded(
                                child: _buildFormTextField(
                                  'GPS — Longitude',
                                  _gpsLongitudeController,
                                  isDark,
                                ),
                              ),
                              SizedBox(width: 8.w),
                              ElevatedButton.icon(
                                onPressed: _isFormLocked
                                    ? null
                                    : () {
                                        setState(() {
                                          _gpsLatitudeController.text =
                                              '9.939526';
                                          _gpsLongitudeController.text =
                                              '78.128819';
                                        });
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  '📍 Coordinates captured: 9.939526, 78.128819',
                                                ),
                                                duration: Duration(seconds: 2),
                                              ),
                                            );
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF1E40AF),
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 12.w,
                                    vertical: 11.h,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8.r),
                                  ),
                                ),
                                icon: Icon(Icons.my_location, size: 15.sp),
                                label: Text(
                                  'Get',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5.sp,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 4.h),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Opening coordinates in Google Maps...',
                                    ),
                                  ),
                                );
                              },
                              icon: Icon(
                                Icons.map_outlined,
                                size: 14.sp,
                                color: const Color(0xFF1E40AF),
                              ),
                              label: Text(
                                'Open coordinates in Google Maps',
                                style: TextStyle(
                                  color: const Color(0xFF1E40AF),
                                  fontSize: 11.sp,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: 24.h),

                          // ---------------------------------------------------
                          // II. Surrounding Area & Road Details
                          // ---------------------------------------------------
                          _buildSectionTitle(
                            'II. Surrounding Area & Road Details',
                            isDark,
                          ),
                          SizedBox(height: 12.h),

                          _buildFieldLabel('Surrounding Area', isDark),
                          SizedBox(height: 6.h),
                          Wrap(
                            spacing: 8.w,
                            runSpacing: 6.h,
                            children: _surroundingAreaOptions.map((area) {
                              final isSelected =
                                  _selectedSurroundingArea == area;
                              return ChoiceChip(
                                label: Text(
                                  area,
                                  style: TextStyle(fontSize: 11.5.sp),
                                ),
                                selected: isSelected,
                                onSelected: _isFormLocked
                                    ? null
                                    : (val) {
                                        if (val) {
                                          setState(
                                            () =>
                                                _selectedSurroundingArea = area,
                                          );
                                        }
                                      },
                                selectedColor: const Color(0xFF1E40AF),
                                labelStyle: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : (isDark
                                            ? Colors.white70
                                            : const Color(0xFF334155)),
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              );
                            }).toList(),
                          ),
                          SizedBox(height: 12.h),

                          _buildFormTextField(
                            'Road Width (ft)',
                            _roadWidthController,
                            isDark,
                            placeholder: 'e.g. 30',
                          ),
                          SizedBox(height: 12.h),

                          _buildFieldLabel('Road Type', isDark),
                          SizedBox(height: 8.h),
                          _buildRoadTypeOptions(isDark),
                          SizedBox(height: 14.h),

                          _buildFormTextField(
                            'Land Rate (Local Enquiry) – ₹ / Sq.ft',
                            _landRateController,
                            isDark,
                            placeholder: 'e.g. 1500',
                            keyboardType: TextInputType.number,
                          ),
                          SizedBox(height: 24.h),

                          // ---------------------------------------------------
                          // III. Property Type & Occupancy (Exact from Image 2)
                          // ---------------------------------------------------
                          _buildSectionTitle(
                            'III. Property Type & Occupancy',
                            isDark,
                          ),
                          SizedBox(height: 12.h),

                          _buildFieldLabel('* Property Type', isDark),
                          SizedBox(height: 8.h),
                          _buildPropertyTypeOptions(isDark),
                          SizedBox(height: 14.h),

                          _buildFormTextField(
                            'Property Type — If Others',
                            _propertyTypeIfOthersController,
                            isDark,
                            placeholder: 'Specify if Others selected above',
                          ),
                          SizedBox(height: 14.h),

                          _buildFieldLabel(
                            'Property Occupied By (Floor-wise)',
                            isDark,
                          ),
                          SizedBox(height: 6.h),
                          _buildPropertyOccupancyTable(isDark),

                          Align(
                            alignment: Alignment.centerLeft,
                            child: AntButton.dashed(
                              text: 'Add Floor',
                              icon: Icons.add_rounded,
                              onPressed: _isFormLocked
                                  ? null
                                  : () {
                                      setState(() {
                                        _occupancyRows.add(
                                          _PropertyOccupancyRow(
                                            floor:
                                                'Floor ${_occupancyRows.length + 1}',
                                            occupiedBy: '',
                                            details: '',
                                          ),
                                        );
                                      });
                                    },
                            ),
                          ),
                          SizedBox(height: 14.h),

                          _buildFormTextField(
                            'Rent Amount (If Rented) — ₹',
                            _rentAmountController,
                            isDark,
                            placeholder: 'e.g. 15000',
                            keyboardType: TextInputType.number,
                          ),
                          SizedBox(height: 24.h),

                          // ---------------------------------------------------
                          // IV. Building Details & Amenities
                          // ---------------------------------------------------
                          _buildSectionTitle('IV. Building Details', isDark),
                          SizedBox(height: 10.h),
                          _buildFieldLabel('Building Details Table', isDark),
                          SizedBox(height: 6.h),
                          _buildBuildingDetailsTable(isDark),
                          SizedBox(height: 8.h),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: AntButton.dashed(
                              text: 'Add Floor',
                              icon: Icons.add_rounded,
                              onPressed: _isFormLocked
                                  ? null
                                  : () {
                                      setState(() {
                                        _buildingFloorRows.add(
                                          _BuildingFloorRow(
                                            floor:
                                                'Floor ${_buildingFloorRows.length + 1}',
                                          ),
                                        );
                                      });
                                    },
                            ),
                          ),
                          SizedBox(height: 14.h),

                          // Amenities (Check all that apply)
                          _buildFieldLabel(
                            'Amenities (Check all that apply)',
                            isDark,
                          ),
                          SizedBox(height: 8.h),
                          _buildAmenityCheckboxes(isDark),
                          SizedBox(height: 12.h),

                          _buildFormTextField(
                            'Amenity Details (Borewell depth/type, Compound Wall rft, Cupboard/Shed sqft...)',
                            _amenityDetailsController,
                            isDark,
                            maxLines: 3,
                          ),
                          SizedBox(height: 24.h),

                          // ---------------------------------------------------
                          // V. Boundary Details & Measurements (Exact from Image 3)
                          // ---------------------------------------------------
                          _buildSectionTitle(
                            'V. Boundary Details & Measurements',
                            isDark,
                          ),
                          SizedBox(height: 10.h),
                          _buildFieldLabel(
                            'Boundary Details & Measurements',
                            isDark,
                          ),
                          SizedBox(height: 6.h),
                          _buildBoundaryMeasurementsTable(isDark),
                          SizedBox(height: 8.h),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: AntButton.dashed(
                              text: 'Add Direction',
                              icon: Icons.add_rounded,
                              onPressed: _isFormLocked
                                  ? null
                                  : () {
                                      setState(() {
                                        _boundaryMeasurementRows.add(
                                          _BoundaryMeasurementRow(
                                            direction: '',
                                            measurement: '',
                                            boundary: '',
                                          ),
                                        );
                                      });
                                    },
                            ),
                          ),
                          SizedBox(height: 12.h),

                          Row(
                            children: [
                              Expanded(
                                child: _buildFormTextField(
                                  '* Plot Area (sq.ft)',
                                  _plotAreaController,
                                  isDark,
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                              SizedBox(width: 12.w),
                              Expanded(
                                child: _buildFormTextField(
                                  'Built-up Area (sq.ft)',
                                  _builtUpAreaController,
                                  isDark,
                                  placeholder: 'e.g. 1850',
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 24.h),

                          // ---------------------------------------------------
                          // VI. Site / Land Plan & Building Plan (Exact from Image 3)
                          // ---------------------------------------------------
                          _buildSectionTitle(
                            'VI. Site / Land Plan & Building Plan',
                            isDark,
                          ),
                          SizedBox(height: 10.h),

                          // 1. Site / Land Plan Card
                          Text(
                            'Site / Land Plan [Road & Shape sketch / diagram]',
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Colors.grey[300]
                                  : const Color(0xFF475569),
                            ),
                          ),
                          SizedBox(height: 8.h),
                          _buildPlanCard(
                            title: 'SITE / LAND PLAN',
                            tag: 'Road Frontage',
                            hasPlan: _hasSiteLandPlan,
                            planName: _siteLandPlanName,
                            filePath: _siteLandPlanPath,
                            strokes: _siteLandPlanStrokes,
                            isDark: isDark,
                            onDraw: _isFormLocked
                                ? null
                                : () =>
                                      _showSketchDialog(isBuildingPlan: false),
                            onUpload: _isFormLocked
                                ? null
                                : () => _pickPlanDiagram(isBuildingPlan: false),
                          ),
                          SizedBox(height: 14.h),

                          // 2. Building Plan Card
                          Text(
                            'Building Plan [Floor Layout sketch / diagram]',
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Colors.grey[300]
                                  : const Color(0xFF475569),
                            ),
                          ),
                          SizedBox(height: 8.h),
                          _buildPlanCard(
                            title: 'BUILDING PLAN',
                            tag: 'Road Frontage',
                            hasPlan: _hasBuildingPlan,
                            planName: _buildingPlanName,
                            filePath: _buildingPlanPath,
                            strokes: _buildingPlanStrokes,
                            isDark: isDark,
                            onDraw: _isFormLocked
                                ? null
                                : () => _showSketchDialog(isBuildingPlan: true),
                            onUpload: _isFormLocked
                                ? null
                                : () => _pickPlanDiagram(isBuildingPlan: true),
                          ),
                          SizedBox(height: 24.h),

                          // ---------------------------------------------------
                          // VII. Site Photos & Inspection Uploads (Image 4 exact)
                          // ---------------------------------------------------
                          _buildSectionTitle(
                            'VII. Site Photos & Inspection Uploads',
                            isDark,
                          ),
                          SizedBox(height: 6.h),
                          Text(
                            '* Take photos or upload images from gallery for all required views',
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: isDark
                                  ? Colors.grey[400]
                                  : const Color(0xFF64748B),
                            ),
                          ),
                          SizedBox(height: 12.h),

                          ..._inspectionPhotoSlots.map(
                            (slot) => _buildInspectionPhotoCard(slot, isDark),
                          ),
                          if (_currentStage < 4) ...[
                            SizedBox(height: 14.h),

                            // Blue Guidance Banner (from Image 4)
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.symmetric(
                                horizontal: 16.w,
                                vertical: 12.h,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1E40AF),
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                              child: Text(
                                'Please review the inspection details below and tap "Submit Inspection Report"',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5.sp,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                          SizedBox(height: 24.h),

                          // ---------------------------------------------------
                          // VIII. Remarks & Observations (Exact from Image 3 & 4)
                          // ---------------------------------------------------
                          _buildSectionTitle(
                            'VIII. Remarks & Observations',
                            isDark,
                          ),
                          SizedBox(height: 12.h),

                          _buildFormTextField(
                            'Remarks, if any',
                            _remarksIfAnyController,
                            isDark,
                            placeholder: 'Any general remarks observed during the site inspection',
                            maxLines: 3,
                          ),
                          SizedBox(height: 14.h),

                          _buildFormTextField(
                            'Property Observations',
                            _propertyObservationsController,
                            isDark,
                            placeholder: 'Physical observations of the site, neighborhood, high-tension lines, etc.',
                            maxLines: 3,
                          ),
                          SizedBox(height: 14.h),

                          _buildFormTextField(
                            'Valuation-Related Observations',
                            _valuationObservationsController,
                            isDark,
                            placeholder: 'Prevailing market rates, comparable sales, deviations...',
                            maxLines: 3,
                          ),
                          SizedBox(height: 24.h),

                          // ---------------------------------------------------
                          // Additional Evidence Upload Section
                          // ---------------------------------------------------
                          _buildSectionTitle(
                            'Additional Evidence & Documents',
                            isDark,
                          ),
                          SizedBox(height: 10.h),

                          Container(
                            padding: EdgeInsets.all(16.r),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF1E293B)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(14.r),
                              border: Border.all(
                                color: isDark
                                    ? const Color.fromRGBO(255, 255, 255, 0.08)
                                    : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Column(
                              children: [
                                // WhatsApp-style Noise-Suppressed Voice Recording Field
                                WhatsAppVoiceRecorderField(
                                  voiceNotes: _voiceNotes,
                                  isLocked: _isFormLocked,
                                  isDark: isDark,
                                  recorderService: widget.voiceRecorderService,
                                  onVoiceRecorded: _onVoiceRecorded,
                                  onDeleteVoiceNote: _onDeleteVoiceNote,
                                  onPickExistingAudio: _isFormLocked
                                      ? null
                                      : _pickAudioFile,
                                ),
                                SizedBox(height: 12.h),

                                // Separate Category Upload 1: Property Documents
                                _buildDocumentCategoryUploadCard(
                                  title: 'Property Documents',
                                  subtitle:
                                      'Sale deed, EC, Patta, tax receipt & approval plan',
                                  icon: Icons.description_outlined,
                                  accentColor: const Color(0xFF1E40AF),
                                  category: _propertyDocType,
                                  items: _evidenceList
                                      .where((e) => _isPropertyDocumentType(e.type))
                                      .toList(),
                                  isDark: isDark,
                                ),
                                SizedBox(height: 10.h),

                                // Separate Category Upload 2: Supporting Documents
                                _buildDocumentCategoryUploadCard(
                                  title: 'Supporting Documents',
                                  subtitle:
                                      'ID proof, NOC, utility bills & reference files',
                                  icon: Icons.folder_shared_outlined,
                                  accentColor: const Color(0xFF0D9488),
                                  category: _supportingDocType,
                                  items: _evidenceList
                                      .where((e) => _isSupportingDocumentType(e.type))
                                      .toList(),
                                  isDark: isDark,
                                ),
                                SizedBox(height: 12.h),

                                // Upload Evidence Dotted Card
                                InkWell(
                                  borderRadius: BorderRadius.circular(12.r),
                                  onTap: _isFormLocked
                                      ? null
                                      : _showUploadEvidenceModal,
                                  child: Container(
                                    width: double.infinity,
                                    padding: EdgeInsets.symmetric(
                                      vertical: 22.h,
                                      horizontal: 16.w,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(0xFF334155)
                                          : const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(12.r),
                                      border: Border.all(
                                        color: _isFormLocked
                                            ? const Color(0xFFCBD5E1)
                                            : const Color(0xFF93C5FD),
                                        width: 1.2,
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          _isFormLocked
                                              ? Icons.lock_outline_rounded
                                              : Icons.upload_outlined,
                                          size: 28.sp,
                                          color: _isFormLocked
                                              ? const Color(0xFF94A3B8)
                                              : const Color(0xFF1E40AF),
                                        ),
                                        SizedBox(height: 6.h),
                                        Text(
                                          _isFormLocked
                                              ? 'Evidence uploads locked'
                                              : 'Upload evidence',
                                          style: TextStyle(
                                            fontSize: 14.sp,
                                            fontWeight: FontWeight.bold,
                                            color: _isFormLocked
                                                ? const Color(0xFF64748B)
                                                : const Color(0xFF1E40AF),
                                          ),
                                        ),
                                        SizedBox(height: 4.h),
                                        Text(
                                          'Photos, videos, audio and documents — sorted automatically',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 11.sp,
                                            color: isDark
                                                ? Colors.grey[400]
                                                : const Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                SizedBox(height: 14.h),

                                // Evidence Badges Row (from Image 3 & 4)
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      // Evidence min requirement pill
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 10.w,
                                          vertical: 4.h,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _evidenceList.isNotEmpty
                                              ? const Color(0xFFDCFCE7)
                                              : const Color(0xFFFEE2E2),
                                          borderRadius: BorderRadius.circular(
                                            12.r,
                                          ),
                                          border: Border.all(
                                            color: _evidenceList.isNotEmpty
                                                ? const Color(0xFF86EFAC)
                                                : const Color(0xFFFCA5A5),
                                          ),
                                        ),
                                        child: Text(
                                          'Evidence: ${_evidenceList.length} / min 1 (any type)',
                                          style: TextStyle(
                                            fontSize: 10.5.sp,
                                            fontWeight: FontWeight.bold,
                                            color: _evidenceList.isNotEmpty
                                                ? AppColors.completedGreen
                                                : AppColors.reworkRed,
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: 6.w),
                                      _buildEvidenceChip(
                                        'Photos: ${_evidenceList.where((e) => e.type == 'Photo').length}',
                                        isDark,
                                      ),
                                      SizedBox(width: 6.w),
                                      _buildEvidenceChip(
                                        'Videos: ${_evidenceList.where((e) => e.type == 'Video').length}',
                                        isDark,
                                      ),
                                      SizedBox(width: 6.w),
                                      _buildEvidenceChip(
                                        'Audio: ${_evidenceList.where((e) => e.type == 'Audio').length}',
                                        isDark,
                                      ),
                                      SizedBox(width: 6.w),
                                      _buildEvidenceChip(
                                        'Property Documents: ${_evidenceList.where((e) => _isPropertyDocumentType(e.type)).length}',
                                        isDark,
                                      ),
                                      SizedBox(width: 6.w),
                                      _buildEvidenceChip(
                                        'Supporting Documents: ${_evidenceList.where((e) => _isSupportingDocumentType(e.type)).length}',
                                        isDark,
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(height: 12.h),

                                // Uploaded Media Evidence List (Photos, Videos, Audio;
                                // Property & Supporting Documents appear in their cards above)
                                if (_evidenceList.any((e) => !_isDocumentType(e.type))) ...[
                                  ..._evidenceList
                                      .where((e) => !_isDocumentType(e.type))
                                      .map((item) => _buildEvidenceRow(item, isDark)),
                                ],

                                SizedBox(height: 6.h),
                                Text(
                                  'Files stay on this device for the demo — they are not uploaded to a server.',
                                  style: TextStyle(
                                    fontSize: 10.5.sp,
                                    fontStyle: FontStyle.italic,
                                    color: isDark
                                        ? Colors.grey[500]
                                        : AppColors.textLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 24.h),

                          // ---------------------------------------------------
                          // Bottom Actions: Save Draft & Submit Inspection
                          // ---------------------------------------------------
                          if (_currentStage < 4) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _saveInspectionDraft,
                                    style: OutlinedButton.styleFrom(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 8.w,
                                        vertical: 14.h,
                                      ),
                                      side: const BorderSide(
                                        color: Color(0xFFCBD5E1),
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10.r),
                                      ),
                                    ),
                                    icon: Icon(
                                      Icons.save_outlined,
                                      size: 18.sp,
                                    ),
                                    label: Text(
                                      'Save Draft',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13.sp,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(width: 12.w),
                                Expanded(
                                  flex: 2,
                                  child: ElevatedButton.icon(
                                    onPressed: _submitInspectionForm,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF1E40AF),
                                      foregroundColor: Colors.white,
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 10.w,
                                        vertical: 14.h,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10.r),
                                      ),
                                      elevation: 0,
                                    ),
                                    icon: Icon(
                                      Icons.send_rounded,
                                      size: 18.sp,
                                    ),
                                    label: Text(
                                      'Submit Inspection Report',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13.5.sp,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ] else ...[
                            if (!_isFormLocked) ...[
                              Container(
                                width: double.infinity,
                                padding: EdgeInsets.symmetric(
                                  horizontal: 14.w,
                                  vertical: 12.h,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF78350F)
                                            .withValues(alpha: 0.25)
                                      : const Color(0xFFFFFBEB),
                                  borderRadius: BorderRadius.circular(10.r),
                                  border: Border.all(
                                    color: const Color(0xFFF59E0B)
                                        .withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.edit_calendar_outlined,
                                      color: isDark
                                          ? const Color(0xFFFBBF24)
                                          : const Color(0xFFB45309),
                                      size: 20.sp,
                                    ),
                                    SizedBox(width: 8.w),
                                    Expanded(
                                      child: Text(
                                        'Completed — Editable for 1 hour ($_remainingEditLabel)',
                                        style: TextStyle(
                                          color: isDark
                                              ? const Color(0xFFFDE68A)
                                              : const Color(0xFF92400E),
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12.5.sp,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: 12.h),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: _saveCompletedEdits,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF1E40AF),
                                    foregroundColor: Colors.white,
                                    padding: EdgeInsets.symmetric(
                                      vertical: 14.h,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10.r),
                                    ),
                                    elevation: 0,
                                  ),
                                  icon: Icon(
                                    Icons.save_as_rounded,
                                    size: 18.sp,
                                  ),
                                  label: Text(
                                    'Update Inspection Report',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13.5.sp,
                                    ),
                                  ),
                                ),
                              ),
                            ] else
                              Container(
                                width: double.infinity,
                                padding: EdgeInsets.all(14.r),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF064E3B)
                                            .withValues(alpha: 0.35)
                                      : const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(10.r),
                                  border: Border.all(
                                    color: isDark
                                        ? AppColors.completedGreen.withValues(
                                            alpha: 0.4,
                                          )
                                        : const Color(0xFFA7F3D0),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.verified_rounded,
                                      color: AppColors.completedGreen,
                                      size: 22.sp,
                                    ),
                                    SizedBox(width: 8.w),
                                    Flexible(
                                      child: Text(
                                        'Inspection Report Finalized & Locked (1 hr window ended)',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: isDark
                                              ? const Color(0xFF6EE7B7)
                                              : AppColors.completedGreen,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13.sp,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 32.h),
            ],
          ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Helper Widgets: Headings & Fields
  // ---------------------------------------------------------------------------
  Widget _buildSectionTitle(String title, bool isDark) {
    return Container(
      padding: EdgeInsets.only(bottom: 6.h),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Color(0xFF1E40AF), width: 1.8),
        ),
      ),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14.5.sp,
          fontWeight: FontWeight.bold,
          color: const Color(0xFF1E40AF),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label, bool isDark) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 12.sp,
        fontWeight: FontWeight.w600,
        color: isDark ? Colors.grey[300] : const Color(0xFF475569),
      ),
    );
  }

  Widget _buildFormTextField(
    String label,
    TextEditingController controller,
    bool isDark, {
    String? placeholder,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    IconData? suffixIcon,
    VoidCallback? onSuffixTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel(label, isDark),
        SizedBox(height: 5.h),
        TextField(
          controller: controller,
          enabled: !_isFormLocked,
          maxLines: maxLines,
          keyboardType: keyboardType,
          style: TextStyle(fontSize: 12.5.sp),
          decoration: InputDecoration(
            hintText: placeholder,
            hintStyle: TextStyle(color: const Color(0xFF94A3B8), fontSize: 12.sp),
            isDense: true,
            filled: true,
            fillColor: isDark
                ? const Color(0xFF334155)
                : const Color(0xFFF8FAFC),
            contentPadding: EdgeInsets.symmetric(
              horizontal: 10.w,
              vertical: 9.h,
            ),
            suffixIcon: suffixIcon != null
                ? InkWell(
                    onTap: onSuffixTap,
                    child: Icon(
                      suffixIcon,
                      size: 18.sp,
                      color: onSuffixTap == null
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF1E40AF),
                    ),
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6.r),
              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6.r),
              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6.r),
              borderSide: const BorderSide(
                color: Color(0xFF1E40AF),
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentCategoryUploadCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required String category,
    required List<_EvidenceItem> items,
    required bool isDark,
  }) {
    final cardBg = isDark
        ? const Color(0xFF0F172A)
        : accentColor.withValues(alpha: 0.04);
    final borderColor = _isFormLocked
        ? (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1))
        : accentColor.withValues(alpha: 0.4);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: borderColor, width: 1.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(8.r),
            onTap: _isFormLocked
                ? null
                : () => _showDocumentUploadSheet(category: category),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 36.r,
                  height: 36.r,
                  decoration: BoxDecoration(
                    color: _isFormLocked
                        ? const Color(0xFF94A3B8).withValues(alpha: 0.16)
                        : accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(
                    _isFormLocked ? Icons.lock_outline_rounded : icon,
                    size: 19.sp,
                    color:
                        _isFormLocked ? const Color(0xFF94A3B8) : accentColor,
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6.w,
                        runSpacing: 4.h,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 12.5.sp,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF1E293B),
                            ),
                          ),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 7.w,
                              vertical: 2.h,
                            ),
                            decoration: BoxDecoration(
                              color: items.isNotEmpty
                                  ? accentColor.withValues(alpha: 0.14)
                                  : (isDark
                                        ? const Color(0xFF334155)
                                        : const Color(0xFFE2E8F0)),
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            child: Text(
                              '${items.length}',
                              style: TextStyle(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w700,
                                color: items.isNotEmpty
                                    ? accentColor
                                    : (isDark
                                          ? Colors.grey[300]
                                          : const Color(0xFF475569)),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5.sp,
                          color: isDark
                              ? Colors.grey[400]
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: _isFormLocked
                        ? const Color(0xFFE2E8F0)
                        : accentColor,
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isFormLocked
                            ? Icons.lock_outline_rounded
                            : Icons.upload_rounded,
                        size: 14.sp,
                        color: _isFormLocked
                            ? const Color(0xFF64748B)
                            : Colors.white,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        _isFormLocked ? 'Locked' : 'Upload',
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          color: _isFormLocked
                              ? const Color(0xFF64748B)
                              : Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (items.isNotEmpty) ...[
            SizedBox(height: 10.h),
            ...items.map(
              (item) => _buildEvidenceRow(
                item,
                isDark,
                accentColor: accentColor,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEvidenceRow(
    _EvidenceItem item,
    bool isDark, {
    Color accentColor = const Color(0xFF1E40AF),
  }) {
    final hasFile = item.filePath != null && File(item.filePath!).existsSync();
    final showImageThumb =
        hasFile && (item.type == 'Photo' || _isImagePath(item.filePath));
    final isSupportingDoc = _isSupportingDocumentType(item.type);

    return Container(
      margin: EdgeInsets.only(bottom: 6.h),
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF334155)
            : accentColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Row(
        children: [
          if (showImageThumb)
            GestureDetector(
              onTap: () => _showImagePreviewDialog(item.filePath!, item.name),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4.r),
                child: Image.file(
                  File(item.filePath!),
                  width: 32.r,
                  height: 32.r,
                  fit: BoxFit.cover,
                ),
              ),
            )
          else
            Icon(
              item.type == 'Photo'
                  ? Icons.image_outlined
                  : item.type == 'Video'
                  ? Icons.videocam_rounded
                  : item.type == 'Audio'
                  ? Icons.audiotrack_rounded
                  : isSupportingDoc
                  ? Icons.folder_shared_outlined
                  : (_isPropertyDocumentType(item.type)
                        ? Icons.description_outlined
                        : Icons.attach_file),
              size: 18.sp,
              color: accentColor,
            ),
          SizedBox(width: 8.w),
          Expanded(
            child: InkWell(
              onTap: hasFile
                  ? () {
                      if (showImageThumb) {
                        _showImagePreviewDialog(item.filePath!, item.name);
                      } else {
                        _showMediaInfoDialog(item);
                      }
                    }
                  : () => _showMediaInfoDialog(item),
              child: Text(
                '${item.name} (${item.size}) · ${item.time}',
                style: TextStyle(
                  fontSize: 10.5.sp,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : accentColor,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.close_rounded,
              size: 16.sp,
              color: _isFormLocked ? Colors.grey : Colors.red,
            ),
            padding: EdgeInsets.zero,
            constraints: BoxConstraints(minWidth: 26.r, minHeight: 26.r),
            style: IconButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size(26.r, 26.r),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: _isFormLocked
                ? null
                : () {
                    setState(() {
                      _evidenceList.removeWhere((e) => e.id == item.id);
                      _voiceNotes.removeWhere((n) => n.id == item.id);
                    });
                  },
          ),
        ],
      ),
    );
  }

  Widget _buildEvidenceChip(String label, bool isDark) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5.sp,
          fontWeight: FontWeight.w500,
          color: isDark ? Colors.grey[300] : const Color(0xFF475569),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Plan Card Widget (Site / Land Plan & Building Plan)
  // ---------------------------------------------------------------------------
  Widget _buildPlanCard({
    required String title,
    required String tag,
    String? subtitle,
    required bool hasPlan,
    String? planName,
    String? filePath,
    List<List<Offset>>? strokes,
    required bool isDark,
    required VoidCallback? onDraw,
    required VoidCallback? onUpload,
  }) {
    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (subtitle != null) ...[
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.grey[300] : const Color(0xFF475569),
              ),
            ),
            SizedBox(height: 8.h),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1E40AF),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFCCFBF1),
                  borderRadius: BorderRadius.circular(6.r),
                ),
                child: Text(
                  tag,
                  style: TextStyle(
                    fontSize: 10.sp,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F766E),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              ElevatedButton.icon(
                onPressed: onDraw,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E40AF),
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 8.h,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
                icon: Icon(Icons.edit_outlined, size: 15.sp),
                label: Text(
                  'Draw Sketch',
                  style: TextStyle(fontSize: 12.sp),
                ),
              ),
              OutlinedButton.icon(
                onPressed: onUpload,
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 8.h,
                  ),
                  side: BorderSide(
                    color: onUpload == null
                        ? const Color(0xFFCBD5E1)
                        : const Color(0xFF64748B),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
                icon: Icon(
                  Icons.upload_file_outlined,
                  size: 15.sp,
                  color: onUpload == null
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                ),
                label: Text(
                  'Upload Diagram',
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: onUpload == null
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),

          // Plan Preview Box with ===== ROAD =====
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 10.w),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8.r),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 3.h,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF1E293B)
                        : const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(4.r),
                    border: Border.all(color: const Color(0xFF86EFAC)),
                  ),
                  child: Text(
                    '===== ROAD =====',
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF15803D),
                    ),
                  ),
                ),
                SizedBox(height: 10.h),
                if (filePath != null && File(filePath).existsSync()) ...[
                  GestureDetector(
                    onTap: () => _showImagePreviewDialog(filePath, title),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8.r),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Image.file(
                            File(filePath),
                            height: 130.h,
                            width: double.infinity,
                            fit: BoxFit.contain,
                          ),
                          Positioned(
                            bottom: 6.h,
                            right: 6.w,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 6.w,
                                vertical: 2.h,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0x99000000),
                                borderRadius: BorderRadius.circular(4.r),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.zoom_in,
                                    color: Colors.white,
                                    size: 12.sp,
                                  ),
                                  SizedBox(width: 3.w),
                                  Text(
                                    'Preview',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.completedGreen,
                        size: 16.sp,
                      ),
                      SizedBox(width: 6.w),
                      Expanded(
                        child: Text(
                          planName ?? 'Diagram uploaded',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.bold,
                            color: AppColors.completedGreen,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ] else if (strokes != null && strokes.isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8.r),
                    child: Container(
                      height: 130.h,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: CustomPaint(
                        painter: _SketchPainter(
                          strokes: strokes,
                          color: const Color(0xFF1E40AF),
                          strokeWidth: 2.2,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.completedGreen,
                        size: 16.sp,
                      ),
                      SizedBox(width: 6.w),
                      Flexible(
                        child: Text(
                          planName ?? 'Hand-drawn sketch attached',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.bold,
                            color: AppColors.completedGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  Text(
                    'No plan sketch or diagram attached yet\nDraw sketch on canvas or upload layout image above',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5.sp,
                      color: isDark
                          ? Colors.grey[400]
                          : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Road Type Circular Radio Options (Exact from Image 2)
  // ---------------------------------------------------------------------------
  Widget _buildRoadTypeOptions(bool isDark) {
    Widget buildRadioItem(String type) {
      final isSelected = _selectedRoadType == type;
      return InkWell(
        onTap: _isFormLocked
            ? null
            : () {
                setState(() {
                  _selectedRoadType = type;
                });
              },
        borderRadius: BorderRadius.circular(4.r),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 4.h, horizontal: 2.w),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 18.r,
                height: 18.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF1E40AF)
                        : const Color(0xFFCBD5E1),
                    width: 1.5,
                  ),
                ),
                child: isSelected
                    ? Center(
                        child: Container(
                          width: 10.r,
                          height: 10.r,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF1E40AF),
                          ),
                        ),
                      )
                    : null,
              ),
              SizedBox(width: 8.w),
              Text(
                type,
                style: TextStyle(
                  fontSize: 13.sp,
                  color: isDark ? Colors.white70 : const Color(0xFF1E293B),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Wrap(
      spacing: 18.w,
      runSpacing: 8.h,
      children: [
        buildRadioItem('Tar'),
        buildRadioItem('Mud'),
        buildRadioItem('Concrete'),
        buildRadioItem('Paver Block'),
        buildRadioItem('Others'),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Property Type Options (Exact 3-Row Layout from Image 2)
  // ---------------------------------------------------------------------------
  Widget _buildPropertyTypeOptions(bool isDark) {
    Widget buildRadioItem(String type) {
      final isSelected = _selectedPropertyType == type;
      return InkWell(
        onTap: _isFormLocked
            ? null
            : () {
                setState(() {
                  _selectedPropertyType = type;
                });
              },
        borderRadius: BorderRadius.circular(4.r),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 4.h, horizontal: 2.w),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 18.r,
                height: 18.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF1E40AF)
                        : const Color(0xFFCBD5E1),
                    width: 1.5,
                  ),
                ),
                child: isSelected
                    ? Center(
                        child: Container(
                          width: 10.r,
                          height: 10.r,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF1E40AF),
                          ),
                        ),
                      )
                    : null,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  type,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    color: isDark ? Colors.white70 : const Color(0xFF1E293B),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: buildRadioItem('Individual House')),
            SizedBox(width: 10.w),
            Expanded(child: buildRadioItem('Shop')),
          ],
        ),
        SizedBox(height: 6.h),
        Row(
          children: [
            Expanded(child: buildRadioItem('Flat / Apartment')),
            SizedBox(width: 10.w),
            Expanded(child: buildRadioItem('Vacant Land')),
          ],
        ),
        SizedBox(height: 6.h),
        Row(
          children: [
            Expanded(child: buildRadioItem('Agri')),
            SizedBox(width: 6.w),
            Expanded(child: buildRadioItem('Office')),
            SizedBox(width: 6.w),
            Expanded(child: buildRadioItem('Others')),
          ],
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Shared Rounded Table Helpers (Smooth Corners, Dividers & Pill Controls)
  // ---------------------------------------------------------------------------
  Widget _buildRoundedTableContainer({
    required bool isDark,
    required Widget child,
  }) {
    final borderColor = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFCBD5E1);
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: isDark
            ? []
            : const [
                BoxShadow(
                  color: Color.fromRGBO(15, 23, 42, 0.05),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: borderColor, width: 1.1),
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(14.r), child: child),
    );
  }

  Widget _buildStyledTable({
    required bool isDark,
    required Map<int, TableColumnWidth> columnWidths,
    required List<Widget> headerCells,
    required List<List<Widget>> bodyRows,
    bool scrollable = false,
  }) {
    final bodyDividerColor = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFE2E8F0);
    final headerTable = Table(
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      columnWidths: columnWidths,
      border: TableBorder(
        verticalInside: BorderSide(
          color: Colors.white.withValues(alpha: 0.24),
          width: 1,
        ),
      ),
      children: [
        TableRow(
          decoration: _buildTableHeaderDecoration(),
          children: headerCells,
        ),
      ],
    );

    final bodyTable = Table(
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      columnWidths: columnWidths,
      border: TableBorder(
        top: BorderSide(color: bodyDividerColor, width: 1),
        horizontalInside: BorderSide(color: bodyDividerColor, width: 1),
        verticalInside: BorderSide(color: bodyDividerColor, width: 1),
      ),
      children: bodyRows.asMap().entries.map((entry) {
        return TableRow(
          decoration: _buildTableRowDecoration(entry.key, isDark),
          children: entry.value,
        );
      }).toList(),
    );

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: scrollable
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.stretch,
      children: [headerTable, bodyTable],
    );

    return _buildRoundedTableContainer(
      isDark: isDark,
      child: scrollable
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: content,
            )
          : content,
    );
  }

  BoxDecoration _buildTableHeaderDecoration() {
    return const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xFF1E3A8A), Color(0xFF1E40AF), Color(0xFF2563EB)],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ),
    );
  }

  BoxDecoration _buildTableRowDecoration(int index, bool isDark) {
    final isEven = index.isEven;
    return BoxDecoration(
      color: isDark
          ? (isEven ? const Color(0xFF1E293B) : const Color(0xFF243044))
          : (isEven ? Colors.white : const Color(0xFFF8FAFC)),
    );
  }

  Widget _buildTableHeaderCell(
    String text, {
    EdgeInsetsGeometry? padding,
    double fontSize = 10.5,
  }) {
    return Padding(
      padding: padding ?? EdgeInsets.symmetric(vertical: 12.h, horizontal: 10.w),
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: fontSize.sp,
          letterSpacing: 0.35,
        ),
      ),
    );
  }

  Widget _buildTableTextField({
    required TextEditingController controller,
    required bool isDark,
    String hintText = '',
    FontWeight fontWeight = FontWeight.normal,
    TextInputType? keyboardType,
  }) {
    final borderColor = isDark
        ? const Color(0xFF475569)
        : const Color(0xFFE2E8F0);
    final fillColor = _isFormLocked
        ? (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9))
        : (isDark ? const Color(0xFF334155) : Colors.white);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 7.h),
      child: SizedBox(
        height: 40.h.clamp(36.0, 48.0),
        child: TextField(
          controller: controller,
          enabled: !_isFormLocked,
          keyboardType: keyboardType,
          textAlignVertical: TextAlignVertical.center,
          style: TextStyle(
            fontWeight: fontWeight,
            fontSize: 11.5.sp,
            color: isDark ? Colors.white : const Color(0xFF1E293B),
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: hintText,
            hintStyle: TextStyle(
              fontSize: 11.5.sp,
              color: isDark ? Colors.grey[500] : const Color(0xFF94A3B8),
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: 10.w,
              vertical: 10.h,
            ),
            filled: true,
            fillColor: fillColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10.r),
              borderSide: BorderSide(color: borderColor, width: 1),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10.r),
              borderSide: BorderSide(color: borderColor, width: 1),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10.r),
              borderSide: BorderSide(
                color: isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFE2E8F0),
                width: 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10.r),
              borderSide: const BorderSide(
                color: Color(0xFF2563EB),
                width: 1.5,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTableDropdownCell({
    required bool isDark,
    required Widget child,
    bool isSelected = false,
  }) {
    final borderColor = isSelected
        ? (_isFormLocked ? const Color(0xFF93C5FD) : const Color(0xFF2563EB))
        : (isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1));

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 7.h),
      child: Container(
        height: 40.h.clamp(36.0, 48.0),
        padding: EdgeInsets.symmetric(horizontal: 10.w),
        decoration: BoxDecoration(
          color: _isFormLocked
              ? (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9))
              : (isDark ? const Color(0xFF334155) : Colors.white),
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: borderColor,
            width: isSelected && !_isFormLocked ? 1.5 : 1.0,
          ),
        ),
        child: child,
      ),
    );
  }

  Widget _buildTableDeleteCell({
    required bool isDark,
    required VoidCallback? onPressed,
  }) {
    final enabled = onPressed != null;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h, horizontal: 4.w),
      child: Center(
        child: Material(
          color: enabled
              ? (isDark
                    ? const Color(0xFF7F1D1D).withValues(alpha: 0.35)
                    : const Color(0xFFFEF2F2))
              : (isDark
                    ? const Color(0xFF334155).withValues(alpha: 0.4)
                    : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(10.r),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(10.r),
            child: SizedBox(
              width: 34.r,
              height: 34.r,
              child: Icon(
                Icons.delete_outline_rounded,
                size: 17.sp,
                color: enabled ? const Color(0xFFEF4444) : Colors.grey,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Property Occupied By Table (Exact Dropdown & Columns from Image 2)
  // ---------------------------------------------------------------------------
  Widget _buildPropertyOccupancyTable(bool isDark) {
    return _buildStyledTable(
      isDark: isDark,
      scrollable: true,
      columnWidths: {
        0: FixedColumnWidth(88.w),
        1: FixedColumnWidth(218.w),
        2: FixedColumnWidth(185.w),
        3: FixedColumnWidth(54.w),
      },
      headerCells: [
        _buildTableHeaderCell('FLOOR'),
        _buildTableHeaderCell('OCCUPIED BY'),
        _buildTableHeaderCell('TENANT DETAILS'),
        _buildTableHeaderCell(
          '',
          padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 4.w),
        ),
      ],
      bodyRows: _occupancyRows.map((row) {
        final hasSelection = row.occupiedBy.isNotEmpty;
        return [
          _buildTableTextField(
            controller: row.floorController,
            isDark: isDark,
            hintText: 'e.g. GF',
            fontWeight: FontWeight.w600,
          ),
          _buildTableDropdownCell(
            isDark: isDark,
            isSelected: hasSelection,
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: hasSelection ? row.occupiedBy : null,
                borderRadius: BorderRadius.circular(12.r),
                menuMaxHeight: 320.h,
                elevation: 8,
                hint: Text(
                  'Select',
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    color: isDark ? Colors.grey[400] : const Color(0xFF94A3B8),
                  ),
                ),
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white : const Color(0xFF1E293B),
                ),
                isExpanded: true,
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18.sp,
                  color: hasSelection ? const Color(0xFF64748B) : Colors.grey,
                ),
                dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                items: [
                  DropdownMenuItem(
                    value: 'Self',
                    child: Text('Self', style: TextStyle(fontSize: 12.sp)),
                  ),
                  DropdownMenuItem(
                    value: 'Tenants',
                    child: Text('Tenants', style: TextStyle(fontSize: 12.sp)),
                  ),
                  DropdownMenuItem(
                    value: 'Both (Owner & Tenant)',
                    child: Text(
                      'Both (Owner & Tenant)',
                      style: TextStyle(fontSize: 12.sp),
                      softWrap: false,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'Vacant',
                    child: Text('Vacant', style: TextStyle(fontSize: 12.sp)),
                  ),
                ],
                onChanged: _isFormLocked
                    ? null
                    : (val) {
                        if (val != null) {
                          setState(() {
                            row.occupiedBy = val;
                          });
                        }
                      },
              ),
            ),
          ),
          _buildTableTextField(
            controller: row.detailsController,
            isDark: isDark,
            hintText: 'Details',
          ),
          _buildTableDeleteCell(
            isDark: isDark,
            onPressed: _isFormLocked
                ? null
                : () {
                    if (_occupancyRows.length > 1) {
                      setState(() {
                        row.dispose();
                        _occupancyRows.remove(row);
                      });
                    }
                  },
          ),
        ];
      }).toList(),
    );
  }

  // ---------------------------------------------------------------------------
  // Table 2: Building Details Table (Exact Columns & Dropdowns from Images 1-7)
  // ---------------------------------------------------------------------------
  Widget _buildBuildingDetailsTable(bool isDark) {
    return _buildStyledTable(
      isDark: isDark,
      scrollable: true,
      columnWidths: {
        0: FixedColumnWidth(96.w), // FLOOR (editable)
        1: FixedColumnWidth(155.w), // ROOF & HEIGHT
        2: FixedColumnWidth(148.w), // FLOORING
        3: FixedColumnWidth(114.w), // Y.O.C. / AGE
        4: FixedColumnWidth(164.w), // CONDITION OF BUILDING
        5: FixedColumnWidth(184.w), // TYPE (1BHK / 2BHK / 3BHK)
        6: FixedColumnWidth(215.w), // WORK COMPLETED / CURRENT STATUS
        7: FixedColumnWidth(100.w), // AREA
        8: FixedColumnWidth(54.w), // Action / Delete
      },
      headerCells: [
        _buildTableHeaderCell('FLOOR'),
        _buildTableHeaderCell('ROOF & HEIGHT'),
        _buildTableHeaderCell('FLOORING'),
        _buildTableHeaderCell('Y.O.C. / AGE'),
        _buildTableHeaderCell('CONDITION OF BUILDING'),
        _buildTableHeaderCell('TYPE (1BHK / 2BHK / 3BHK)'),
        _buildTableHeaderCell('WORK COMPLETED / CURRENT STATUS'),
        _buildTableHeaderCell('AREA'),
        _buildTableHeaderCell(
          '',
          padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 4.w),
        ),
      ],
      bodyRows: _buildingFloorRows.map((row) {
        return [
          // 0. FLOOR (editable)
          _buildTableTextField(
            controller: row.floorController,
            isDark: isDark,
            hintText: 'e.g. GF',
            fontWeight: FontWeight.w600,
          ),
          // 1. ROOF & HEIGHT
          _buildTableTextField(
            controller: row.roofHeightController,
            isDark: isDark,
            hintText: 'e.g. RCC Roof · 10.5 ft',
          ),
          // 2. FLOORING
          _buildTableTextField(
            controller: row.flooringController,
            isDark: isDark,
            hintText: 'e.g. Vitrified Tiles',
          ),
          // 3. Y.O.C. / AGE
          _buildTableTextField(
            controller: row.yocAgeController,
            isDark: isDark,
            hintText: 'e.g. 2020 / 6 yrs',
          ),
          // 4. CONDITION OF BUILDING (Dropdown: Good, Average, Poor)
          _buildTableDropdownCell(
            isDark: isDark,
            isSelected: row.buildingCondition.isNotEmpty,
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: row.buildingCondition.isEmpty
                    ? null
                    : row.buildingCondition,
                borderRadius: BorderRadius.circular(12.r),
                menuMaxHeight: 320.h,
                elevation: 8,
                hint: Text(
                  'Select',
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    color: isDark ? Colors.grey[400] : const Color(0xFF94A3B8),
                  ),
                ),
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white : const Color(0xFF1E293B),
                ),
                isExpanded: true,
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18.sp,
                  color: Colors.grey,
                ),
                dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                items: [
                  DropdownMenuItem(
                    value: 'Good',
                    child: Text('Good', style: TextStyle(fontSize: 12.sp)),
                  ),
                  DropdownMenuItem(
                    value: 'Average',
                    child: Text('Average', style: TextStyle(fontSize: 12.sp)),
                  ),
                  DropdownMenuItem(
                    value: 'Poor',
                    child: Text('Poor', style: TextStyle(fontSize: 12.sp)),
                  ),
                ],
                onChanged: _isFormLocked
                    ? null
                    : (val) {
                        if (val != null) {
                          setState(() {
                            row.buildingCondition = val;
                          });
                        }
                      },
              ),
            ),
          ),
          // 5. TYPE (1BHK / 2BHK / 3BHK) (Dropdown: 1BHK, 2BHK, 3BHK, 4BHK, Shop / Office, Others)
          _buildTableDropdownCell(
            isDark: isDark,
            isSelected: row.propertyType.isNotEmpty,
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: row.propertyType.isEmpty ? null : row.propertyType,
                borderRadius: BorderRadius.circular(12.r),
                menuMaxHeight: 320.h,
                elevation: 8,
                hint: Text(
                  'Select',
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    color: isDark ? Colors.grey[400] : const Color(0xFF94A3B8),
                  ),
                ),
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white : const Color(0xFF1E293B),
                ),
                isExpanded: true,
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18.sp,
                  color: Colors.grey,
                ),
                dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                items: [
                  DropdownMenuItem(
                    value: '1BHK',
                    child: Text('1BHK', style: TextStyle(fontSize: 12.sp)),
                  ),
                  DropdownMenuItem(
                    value: '2BHK',
                    child: Text('2BHK', style: TextStyle(fontSize: 12.sp)),
                  ),
                  DropdownMenuItem(
                    value: '3BHK',
                    child: Text('3BHK', style: TextStyle(fontSize: 12.sp)),
                  ),
                  DropdownMenuItem(
                    value: '4BHK',
                    child: Text('4BHK', style: TextStyle(fontSize: 12.sp)),
                  ),
                  DropdownMenuItem(
                    value: 'Shop / Office',
                    child: Text(
                      'Shop / Office',
                      style: TextStyle(fontSize: 12.sp),
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'Others',
                    child: Text('Others', style: TextStyle(fontSize: 12.sp)),
                  ),
                ],
                onChanged: _isFormLocked
                    ? null
                    : (val) {
                        if (val != null) {
                          setState(() {
                            row.propertyType = val;
                          });
                        }
                      },
              ),
            ),
          ),
          // 6. WORK COMPLETED / CURRENT STATUS (Dropdown from Ant Design)
          _buildTableDropdownCell(
            isDark: isDark,
            isSelected: row.workCompleted.isNotEmpty,
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _workCompletedOptions.contains(row.workCompleted)
                    ? row.workCompleted
                    : (row.workCompleted.isNotEmpty ? 'Others' : null),
                borderRadius: BorderRadius.circular(12.r),
                menuMaxHeight: 320.h,
                elevation: 8,
                hint: Text(
                  'Select Status',
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    color: isDark ? Colors.grey[400] : const Color(0xFF94A3B8),
                  ),
                ),
                isExpanded: true,
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18.sp,
                  color: AntColors.primary,
                ),
                dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                items: _workCompletedOptions.map((opt) {
                  return DropdownMenuItem<String>(
                    value: opt,
                    child: Text(
                      opt,
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        fontWeight: opt == '100% Completed'
                            ? FontWeight.w600
                            : FontWeight.normal,
                        color: opt == '100% Completed'
                            ? const Color(0xFF16A34A)
                            : (isDark ? Colors.white : const Color(0xFF1E293B)),
                      ),
                    ),
                  );
                }).toList(),
                onChanged: _isFormLocked
                    ? null
                    : (val) {
                        if (val != null) {
                          setState(() {
                            row.workCompleted = val;
                            row.workCompletedController.text = val;
                          });
                        }
                      },
              ),
            ),
          ),
          // 7. AREA
          _buildTableTextField(
            controller: row.areaController,
            isDark: isDark,
            hintText: 'e.g. 1200',
            keyboardType: TextInputType.number,
          ),
          // 8. Action / Delete
          _buildTableDeleteCell(
            isDark: isDark,
            onPressed: _isFormLocked
                ? null
                : () {
                    if (_buildingFloorRows.length > 1) {
                      setState(() {
                        row.dispose();
                        _buildingFloorRows.remove(row);
                      });
                    }
                  },
          ),
        ];
      }).toList(),
    );
  }

  // ---------------------------------------------------------------------------
  // Table 3: Boundary Details & Measurements Table (Exact from Image 3)
  // ---------------------------------------------------------------------------
  Widget _buildBoundaryMeasurementsTable(bool isDark) {
    return _buildStyledTable(
      isDark: isDark,
      scrollable: true,
      columnWidths: {
        0: FixedColumnWidth(126.w),
        1: FixedColumnWidth(186.w),
        2: FixedColumnWidth(210.w),
        3: FixedColumnWidth(54.w),
      },
      headerCells: [
        _buildTableHeaderCell('DIRECTION'),
        _buildTableHeaderCell('MEASUREMENT (FT OR M)'),
        _buildTableHeaderCell('BOUNDARIES / DETAILS'),
        _buildTableHeaderCell(
          '',
          padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 4.w),
        ),
      ],
      bodyRows: _boundaryMeasurementRows.map((row) {
        return [
          _buildTableTextField(
            controller: row.directionController,
            isDark: isDark,
            hintText: 'e.g. North',
            fontWeight: FontWeight.w600,
          ),
          _buildTableTextField(
            controller: row.measurementController,
            isDark: isDark,
            hintText: 'e.g. 40 ft',
          ),
          _buildTableTextField(
            controller: row.boundaryController,
            isDark: isDark,
            hintText: 'Adjacent details',
          ),
          _buildTableDeleteCell(
            isDark: isDark,
            onPressed: _isFormLocked
                ? null
                : () {
                    if (_boundaryMeasurementRows.length > 1) {
                      setState(() {
                        row.dispose();
                        _boundaryMeasurementRows.remove(row);
                      });
                    }
                  },
          ),
        ];
      }).toList(),
    );
  }

  // ---------------------------------------------------------------------------
  // Amenities Circular Checkboxes Widget (Exact 2-Column layout from Image 3)
  // ---------------------------------------------------------------------------
  Widget _buildAmenityCheckboxes(bool isDark) {
    const leftAmenities = [
      'Borewell (ft depth & Type)',
      'Compound Wall (rft)',
      'Cupboard Works (Sqft)',
      'Shed (Sqft & Type)',
      'Others',
    ];
    const rightAmenities = [
      'Sump',
      'Septic Tank',
      'Modular Kitchen',
      'Interior / False Ceiling',
    ];

    Widget buildAmenityItem(String title) {
      final isSelected = _selectedAmenities.contains(title);
      return InkWell(
        onTap: _isFormLocked
            ? null
            : () {
                setState(() {
                  if (isSelected) {
                    _selectedAmenities.remove(title);
                  } else {
                    _selectedAmenities.add(title);
                  }
                });
              },
        borderRadius: BorderRadius.circular(4.r),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 4.5.h),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 18.r,
                height: 18.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF1E40AF)
                        : const Color(0xFFCBD5E1),
                    width: 1.5,
                  ),
                  color: isSelected
                      ? const Color(0xFF1E40AF)
                      : Colors.transparent,
                ),
                child: isSelected
                    ? Icon(Icons.check, size: 12.sp, color: Colors.white)
                    : null,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    color: isDark ? Colors.white70 : const Color(0xFF334155),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: leftAmenities.map(buildAmenityItem).toList(),
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: rightAmenities.map(buildAmenityItem).toList(),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Stepper & Accordions (Ant Design Animated Stepper & Accordion)
  // ---------------------------------------------------------------------------
  Widget _buildStepper(bool isDark) {
    return AntSteps(steps: _stages, currentStep: _currentStage);
  }

  Widget _buildAccordionCard({
    required String title,
    required bool isExpanded,
    required bool isDark,
    required VoidCallback onToggle,
    required Widget content,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: isDark
              ? const Color.fromRGBO(255, 255, 255, 0.08)
              : const Color(0xFFE5E7EB),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(12.r),
              bottom: isExpanded ? Radius.zero : Radius.circular(12.r),
            ),
            onTap: onToggle,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 16.w,
                vertical: 14.h,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5.sp,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : AntColors.textPrimary,
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  AnimatedRotation(
                    turns: isExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOutCubic,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20.sp,
                      color: isDark ? Colors.grey[400] : AntColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded)
            Divider(
              height: 1,
              thickness: 1,
              color: isDark ? const Color(0xFF334155) : const Color(0xFFF0F0F0),
            ),
          AnimatedCrossFade(
            firstChild: Padding(
              padding: EdgeInsets.all(16.r),
              child: content,
            ),
            secondChild: const SizedBox.shrink(),
            crossFadeState: isExpanded
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            duration: const Duration(milliseconds: 250),
            sizeCurve: Curves.easeInOutCubic,
          ),
        ],
      ),
    );
  }

  Widget _buildPropertyDetailRow(
    String label,
    String value,
    bool isDark, {
    String? actionText,
    VoidCallback? onAction,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112.w,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.sp,
                color: isDark ? Colors.grey[400] : const Color(0xFF6B7280),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          SizedBox(width: 6.w),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: isDark ? Colors.white : const Color(0xFF1F2937),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (actionText != null) ...[
                  SizedBox(width: 6.w),
                  GestureDetector(
                    onTap: onAction,
                    child: Text(
                      actionText,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: const Color(0xFF1E40AF),
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentItem(String fileName, String badge, bool isDark) {
    return Row(
      children: [
        Icon(
          Icons.description_outlined,
          size: 18.sp,
          color: isDark ? Colors.grey[400] : AppColors.textSecondary,
        ),
        SizedBox(width: 8.w),
        Flexible(
          child: Text(
            fileName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[800] : const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Text(
            badge,
            style: TextStyle(
              fontSize: 11.sp,
              fontWeight: FontWeight.w500,
              color: isDark ? Colors.grey[300] : AppColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/theme/ant_design_theme.dart';
import '../../app/theme/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/employee_model.dart';
import '../../providers/employee_provider.dart';

class EmployeeDetailScreen extends StatefulWidget {
  final EmployeeModel task;
  final EmployeeProvider? provider;

  const EmployeeDetailScreen({super.key, required this.task, this.provider});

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
  final String type; // 'Photo', 'Video', 'Audio', 'Document'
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
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      titlePadding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      title: Row(
        children: [
          const Icon(Icons.draw_rounded, color: AntColors.primary, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.isBuildingPlan
                  ? 'Building Plan Sketch'
                  : 'Site / Land Plan Sketch',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          if (_strokes.isNotEmpty) ...[
            const SizedBox(width: 4),
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _strokes.clear();
                  _currentStroke.clear();
                });
              },
              icon: const Icon(
                Icons.refresh_rounded,
                size: 14,
                color: Colors.redAccent,
              ),
              label: const Text(
                'Clear',
                style: TextStyle(fontSize: 11, color: Colors.redAccent),
              ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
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
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  children: [
                    const Text(
                      'Color: ',
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    const SizedBox(width: 2),
                    _buildColorDot(const Color(0xFF1E40AF)), // Blue
                    _buildColorDot(const Color(0xFF0F172A)), // Black
                    _buildColorDot(const Color(0xFFDC2626)), // Red
                    _buildColorDot(const Color(0xFF16A34A)), // Green
                    const SizedBox(width: 8),
                    const Text(
                      'Pen: ',
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    _buildWidthOption(2.0, 'Thin'),
                    _buildWidthOption(3.5, 'Med'),
                    _buildWidthOption(5.0, 'Thick'),
                  ],
                ),
              ),

              // Canvas with real interactive touch-and-drag sketching
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 230,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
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
                          top: 8,
                          left: 8,
                          child: IgnorePointer(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: const Color(0xFF86EFAC),
                                ),
                              ),
                              child: const Text(
                                '===== ROAD =====',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF15803D),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (_strokes.isEmpty)
                          IgnorePointer(
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.gesture_rounded,
                                    size: 36,
                                    color: Colors.blue[300],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    widget.isBuildingPlan
                                        ? 'Interactive Floor Layout Canvas\n[Touch and drag with finger to draw partitions]'
                                        : 'Interactive Site Plan Canvas\n[Touch and drag with finger to draw boundary shape]',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey,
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
              ),
              const SizedBox(height: 6),
              const Text(
                'Touch and drag to draw boundaries & layout',
                style: TextStyle(
                  fontSize: 10,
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
        margin: const EdgeInsets.symmetric(horizontal: 3),
        width: 17,
        height: 17,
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
        margin: const EdgeInsets.only(left: 3),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF1E40AF) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 9.5,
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
  DateTime? _completedAt;
  Timer? _editWindowTimer;
  bool _isAssignmentExpanded = true;
  bool _isDocumentsExpanded = false;
  bool _isGpsExpanded = false;

  Duration get _remainingEditDuration {
    if (_completedAt == null) return Duration.zero;
    final elapsed = DateTime.now().difference(_completedAt!);
    final remaining = EmployeeModel.editGracePeriod - elapsed;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  bool get _isFormLocked {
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
  // Evidence Upload State (Replacing old photos)
  // ---------------------------------------------------------------------------
  final List<_EvidenceItem> _evidenceList = [];

  @override
  void initState() {
    super.initState();
    _currentStage = widget.task.currentStage.clamp(0, 4);
    _status = widget.task.status;
    _isDraft = widget.task.isDraft;
    _completedAt = widget.task.completedAt;
    if (_currentStage >= 4 && !_isFormLocked) {
      _startEditWindowTimer();
    }

    if (_currentStage >= 2) {
      _visitStartedTime = '23 Nov 2026, 05:45 PM';
      _startLocation = '9.939526° N, 78.128819° E';
    }
    if (_currentStage >= 3) {
      _arrivedTime = '23 Nov 2026, 06:12 PM';
      _arrivalLocation = widget.task.fullAddress.isNotEmpty
          ? widget.task.fullAddress
          : widget.task.location;
      _distanceToProperty = '0.0 km (At site)';
    }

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
        '${widget.task.customerPhone.isNotEmpty ? widget.task.customerPhone : '9876500005'} — 22, Lake View Road, Velachery, Chennai';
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

  // ---------------------------------------------------------------------------
  // Stage Flow Actions
  // ---------------------------------------------------------------------------
  void _onStageButtonPressed() {
    if (_currentStage < _stages.length - 1) {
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

      setState(() {
        _currentStage++;

        final now = DateTime.now();
        final timeStr =
            '${DateFormatter.format(now)}, ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

        if (_currentStage == 1) {
          _status = 'Accepted';
        } else if (_currentStage == 2) {
          _status = 'In Progress';
          _visitStartedTime = timeStr;
          _startLocation = '9.939526° N, 78.128819° E (GPS locked)';
        } else if (_currentStage == 3) {
          _status = 'In Progress';
          _arrivedTime = timeStr;
          _arrivalLocation = widget.task.location;
          _distanceToProperty = '0.0 km (At Site)';
        } else if (_currentStage == 4) {
          _status = 'Completed';
        }
      });

      widget.provider?.advanceTaskStage(widget.task.id);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Stage advanced: ${_stages[_currentStage]}'),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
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

    provider.saveTaskDraft(widget.task.id, _captureInspectionDraft());
    if (!mounted) return;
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
        title: const Text('Submit inspection report?'),
        content: const Text(
          'Submitting will mark this inspection as completed. You can still edit the report for 1 hour after submission.',
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            icon: const Icon(Icons.send_rounded, size: 18),
            label: const Text('Confirm submission'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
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
    setState(() {
      _currentStage = 4;
      _status = 'Completed';
      _isDraft = false;
      _completedAt = completedTime;
    });
    provider.completeTask(widget.task.id, completedTime);
    Navigator.of(context).pop();
  }

  void _saveCompletedEdits() {
    if (_isFormLocked) return;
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
    if (!mounted) return;
    setState(() {
      _evidenceList.add(
        _EvidenceItem(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: name,
          type: type,
          size: sizeLabel,
          time: _currentClockTime(),
          filePath: path,
        ),
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✓ $type attached: $name ($sizeLabel)'),
        backgroundColor: const Color(0xFF1E40AF),
        behavior: SnackBarBehavior.floating,
      ),
    );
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

  Future<void> _pickDocumentFile() async {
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
        await _addPickedMediaFile(
          path: result['path'].toString(),
          name: (result['name'] ?? 'document').toString(),
          type: 'Document',
          knownBytes: (result['size'] as num?)?.toInt(),
        );
      }
    } catch (_) {
      await _pickGalleryImage();
    }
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
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(10),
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
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E40AF),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: hasPhoto
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  hasPhoto ? 'Photo Uploaded' : 'Pending Photo',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: hasPhoto
                        ? const Color(0xFF15803D)
                        : const Color(0xFFDC2626),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            slot.subtitle,
            style: TextStyle(
              fontSize: 10.5,
              color: isDark ? Colors.grey[400] : const Color(0xFF64748B),
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: _isFormLocked
                    ? null
                    : () => _takeInspectionPhoto(slot),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E40AF),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.camera_alt_outlined, size: 15),
                label: Text(
                  hasPhoto ? 'Retake Photo' : 'Take Photo',
                  style: const TextStyle(fontSize: 11.5),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _isFormLocked
                    ? null
                    : () => _pickInspectionPhotoFromGallery(slot),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  side: BorderSide(
                    color: _isFormLocked
                        ? const Color(0xFFCBD5E1)
                        : const Color(0xFF64748B),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: Icon(
                  Icons.photo_library_outlined,
                  size: 15,
                  color: _isFormLocked
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                ),
                label: Text(
                  hasPhoto ? 'Change Photo' : 'Open Gallery',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: _isFormLocked
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                ),
              ),
              if (hasPhoto) ...[
                const Spacer(),
                IconButton(
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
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
            ],
          ),
          if (hasPhoto) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => _showImagePreviewDialog(slot.filePath!, slot.title),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Image.file(
                      File(slot.filePath!),
                      height: 140,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                    Positioned(
                      bottom: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x99000000),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.zoom_in, color: Colors.white, size: 12),
                            SizedBox(width: 3),
                            Text(
                              'Tap to Preview',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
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
            const SizedBox(height: 4),
            Text(
              '✓ ${slot.fileName ?? "Photo attached"}',
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFF15803D),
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Upload ${isBuildingPlan ? "Building" : "Site / Land"} Plan Diagram',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.camera_alt_outlined,
                    color: Color(0xFF1E40AF),
                  ),
                ),
                title: const Text('Capture with Camera'),
                subtitle: const Text(
                  'Take a photo of physical blueprint or plan sheet',
                  style: TextStyle(fontSize: 11),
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
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.photo_library_outlined,
                    color: Color(0xFF1E40AF),
                  ),
                ),
                title: const Text('Choose from Gallery'),
                subtitle: const Text(
                  'Pick diagram or CAD export image from device',
                  style: TextStyle(fontSize: 11),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: Text(title, style: const TextStyle(fontSize: 14)),
              elevation: 0,
              backgroundColor: const Color(0xFF1E40AF),
              foregroundColor: Colors.white,
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 380),
              child: Image.file(
                File(filePath),
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('Unable to preview image file'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showMediaInfoDialog(_EvidenceItem item) {
    final isVideo = item.type == 'Video';
    final isAudio = item.type == 'Audio';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              isVideo
                  ? Icons.videocam_rounded
                  : (isAudio
                        ? Icons.audiotrack_rounded
                        : Icons.description_rounded),
              color: const Color(0xFF1E40AF),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${item.type} Evidence',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.name,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              'Type: ${item.type} · Size: ${item.size} · Attached at ${item.time}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            if (item.filePath != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Saved on device:\n${item.filePath}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF334155),
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E40AF),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showUploadEvidenceModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Upload Evidence',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              const Text(
                'Capture photos, record or pick videos, upload audio notes or property documents',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: Color(0xFF1E40AF),
                ),
                title: const Text('Take Photo with Camera (Geo-tagged)'),
                subtitle: const Text(
                  'Captures real photo using device camera',
                  style: TextStyle(fontSize: 11),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _takePhoto();
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: Color(0xFF0D9488),
                ),
                title: const Text('Choose from Gallery'),
                subtitle: const Text(
                  'Pick photo from device photo gallery',
                  style: TextStyle(fontSize: 11),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickGalleryImage();
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_size_select_actual_outlined,
                  color: Color(0xFF8B5CF6),
                ),
                title: const Text('Pick Multiple Photos from Gallery'),
                subtitle: const Text(
                  'Select multiple inspection photos at once',
                  style: TextStyle(fontSize: 11),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickMultipleGalleryImages();
                },
              ),
              const Divider(height: 12),
              ListTile(
                leading: const Icon(
                  Icons.videocam_outlined,
                  color: Color(0xFFDC2626),
                ),
                title: const Text('Record Video with Camera'),
                subtitle: const Text(
                  'Capture site walkthrough video using camera',
                  style: TextStyle(fontSize: 11),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _recordVideo();
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.video_library_outlined,
                  color: Color(0xFFEA580C),
                ),
                title: const Text('Upload Video from Gallery'),
                subtitle: const Text(
                  'Select MP4 / video file from your device',
                  style: TextStyle(fontSize: 11),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickVideoFromGallery();
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.audiotrack_rounded,
                  color: Color(0xFF0891B2),
                ),
                title: const Text('Upload Audio / Voice Note'),
                subtitle: const Text(
                  'Select MP3, M4A, WAV or recorded audio file',
                  style: TextStyle(fontSize: 11),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickAudioFile();
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.description_outlined,
                  color: Color(0xFFF59E0B),
                ),
                title: const Text('Upload Property Document / Diagram'),
                subtitle: const Text(
                  'Select PDF, document or diagram image',
                  style: TextStyle(fontSize: 11),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickDocumentFile();
                },
              ),
            ],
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
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Inspection Tracking · ${widget.task.fileNo}',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            Text(
              widget.task.propertyName,
              style: const TextStyle(fontSize: 12, color: Color(0xCCFFFFFF)),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14.0),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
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
                      const SizedBox(width: 5),
                    ] else if (_status == 'Completed') ...[
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 12,
                        color: AntColors.success,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      _status,
                      style: TextStyle(
                        fontSize: 12,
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 5-Stage Stepper View
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 14.0,
              ),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : Colors.white,
                borderRadius: BorderRadius.circular(18.0),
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
                    padding: const EdgeInsets.only(left: 4.0, bottom: 12.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Site Inspection Tracking',
                            style: TextStyle(
                              fontSize: 14,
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
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF78350F)
                                        .withValues(alpha: 0.3)
                                  : const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(12),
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
                                fontSize: 10,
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
            const SizedBox(height: 16),

            // Dynamic Stage Action Button
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _currentStage >= 4
                      ? AppColors.completedGreen
                      : const Color(0xFF1E40AF),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _currentStage >= 4 ? null : _onStageButtonPressed,
                icon: Icon(_getButtonIcon(), size: 20),
                label: Text(
                  _getButtonLabel(),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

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
            const SizedBox(height: 14),

            // Accordion 2: Related documents (2)
            _buildAccordionCard(
              title: 'Related documents (2)',
              isExpanded: _isDocumentsExpanded,
              isDark: isDark,
              onToggle: () =>
                  setState(() => _isDocumentsExpanded = !_isDocumentsExpanded),
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDocumentItem('sale_deed.pdf', 'ownership', isDark),
                  const SizedBox(height: 10),
                  _buildDocumentItem('patta_chitta.pdf', 'ownership', isDark),
                  const SizedBox(height: 12),
                  Text(
                    'Document files are held by the office (no server storage in the demo).',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.grey[500] : AppColors.textMuted,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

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
            const SizedBox(height: 18),

            // =================================================================
            // ONLY SHOWN IN STAGES 4 AND 5: EXACT SITE INSPECTION FORM
            // =================================================================
            if (_currentStage >= 3) ...[
              Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : Colors.white,
                  borderRadius: BorderRadius.circular(16.0),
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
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
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(15),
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
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Site Inspection Form',
                              style: TextStyle(
                                fontSize: 16,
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
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _currentStage >= 4
                                  ? (_isFormLocked
                                        ? AppColors.completedGreen
                                        : const Color(0xFFD97706))
                                  : const Color(0xFF1E40AF),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _currentStage >= 4
                                  ? (_isFormLocked ? 'LOCKED' : 'EDIT WINDOW')
                                  : 'STAGE 4/5',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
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
                              size: 16,
                              color: _isFormLocked
                                  ? AppColors.completedGreen
                                  : (isDark
                                        ? const Color(0xFFFBBF24)
                                        : const Color(0xFFB45309)),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _isFormLocked
                                    ? 'Completed section locked · 1-hour edit window ended'
                                    : 'Completed section editable for 1 hr · $_remainingEditLabel',
                                style: TextStyle(
                                  fontSize: 11.5,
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
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ---------------------------------------------------
                          // I. General Information
                          // ---------------------------------------------------
                          _buildSectionTitle('I. General Information', isDark),
                          const SizedBox(height: 12),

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
                              const SizedBox(width: 10),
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
                          const SizedBox(height: 12),

                          _buildFormTextField(
                            '3. Bank & Branch',
                            _bankBranchController,
                            isDark,
                          ),
                          const SizedBox(height: 12),

                          _buildFieldLabel('4. Type of Loan', isDark),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: _loanTypeOptions.map((type) {
                              final isSelected = _selectedLoanType == type;
                              return ChoiceChip(
                                label: Text(
                                  type,
                                  style: const TextStyle(fontSize: 11.5),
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
                          const SizedBox(height: 12),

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
                              const SizedBox(width: 10),
                              Expanded(
                                child: _buildFormTextField(
                                  '* 6. Name of the Owner',
                                  _ownerNameController,
                                  isDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          _buildFormTextField(
                            '7. Phone Number & Owner\'s Residential Address',
                            _phoneAndAddressController,
                            isDark,
                            maxLines: 2,
                          ),
                          const SizedBox(height: 12),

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
                              const SizedBox(width: 10),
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
                          const SizedBox(height: 12),

                          _buildFormTextField(
                            '10. Property Address',
                            _propertyAddressController,
                            isDark,
                            maxLines: 2,
                          ),
                          const SizedBox(height: 12),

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
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildFormTextField(
                                  'GPS — Longitude',
                                  _gpsLongitudeController,
                                  isDark,
                                ),
                              ),
                              const SizedBox(width: 8),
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
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                icon: const Icon(Icons.my_location, size: 16),
                                label: const Text(
                                  'Get',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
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
                              icon: const Icon(
                                Icons.map_outlined,
                                size: 14,
                                color: Color(0xFF1E40AF),
                              ),
                              label: const Text(
                                'Open coordinates in Google Maps',
                                style: TextStyle(
                                  color: Color(0xFF1E40AF),
                                  fontSize: 11,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // ---------------------------------------------------
                          // II. Surrounding Area & Road Details
                          // ---------------------------------------------------
                          _buildSectionTitle(
                            'II. Surrounding Area & Road Details',
                            isDark,
                          ),
                          const SizedBox(height: 12),

                          _buildFieldLabel('Surrounding Area', isDark),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: _surroundingAreaOptions.map((area) {
                              final isSelected =
                                  _selectedSurroundingArea == area;
                              return ChoiceChip(
                                label: Text(
                                  area,
                                  style: const TextStyle(fontSize: 11.5),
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
                          const SizedBox(height: 12),

                          _buildFormTextField(
                            'Road Width (ft)',
                            _roadWidthController,
                            isDark,
                            placeholder: 'e.g. 30',
                          ),
                          const SizedBox(height: 12),

                          _buildFieldLabel('Road Type', isDark),
                          const SizedBox(height: 8),
                          _buildRoadTypeOptions(isDark),
                          const SizedBox(height: 14),

                          _buildFormTextField(
                            'Land Rate (Local Enquiry) – ₹ / Sq.ft',
                            _landRateController,
                            isDark,
                            placeholder: 'e.g. 1500',
                            keyboardType: TextInputType.number,
                          ),
                          const SizedBox(height: 24),

                          // ---------------------------------------------------
                          // III. Property Type & Occupancy (Exact from Image 2)
                          // ---------------------------------------------------
                          _buildSectionTitle(
                            'III. Property Type & Occupancy',
                            isDark,
                          ),
                          const SizedBox(height: 12),

                          _buildFieldLabel('* Property Type', isDark),
                          const SizedBox(height: 8),
                          _buildPropertyTypeOptions(isDark),
                          const SizedBox(height: 14),

                          _buildFormTextField(
                            'Property Type — If Others',
                            _propertyTypeIfOthersController,
                            isDark,
                            placeholder: 'Specify if Others selected above',
                          ),
                          const SizedBox(height: 14),

                          _buildFieldLabel(
                            'Property Occupied By (Floor-wise)',
                            isDark,
                          ),
                          const SizedBox(height: 6),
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
                          const SizedBox(height: 14),

                          _buildFormTextField(
                            'Rent Amount (If Rented) — ₹',
                            _rentAmountController,
                            isDark,
                            placeholder: 'e.g. 15000',
                            keyboardType: TextInputType.number,
                          ),
                          const SizedBox(height: 24),

                          // ---------------------------------------------------
                          // IV. Building Details & Amenities
                          // ---------------------------------------------------
                          _buildSectionTitle('IV. Building Details', isDark),
                          const SizedBox(height: 10),
                          _buildFieldLabel('Building Details Table', isDark),
                          const SizedBox(height: 6),
                          _buildBuildingDetailsTable(isDark),
                          const SizedBox(height: 8),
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
                          const SizedBox(height: 14),

                          // Amenities (Check all that apply)
                          _buildFieldLabel(
                            'Amenities (Check all that apply)',
                            isDark,
                          ),
                          const SizedBox(height: 8),
                          _buildAmenityCheckboxes(isDark),
                          const SizedBox(height: 12),

                          _buildFormTextField(
                            'Amenity Details (Borewell depth/type, Compound Wall rft, Cupboard/Shed sqft...)',
                            _amenityDetailsController,
                            isDark,
                            maxLines: 3,
                          ),
                          const SizedBox(height: 24),

                          // ---------------------------------------------------
                          // V. Boundary Details & Measurements (Exact from Image 3)
                          // ---------------------------------------------------
                          _buildSectionTitle(
                            'V. Boundary Details & Measurements',
                            isDark,
                          ),
                          const SizedBox(height: 10),
                          _buildFieldLabel(
                            'Boundary Details & Measurements',
                            isDark,
                          ),
                          const SizedBox(height: 6),
                          _buildBoundaryMeasurementsTable(isDark),
                          const SizedBox(height: 8),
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
                          const SizedBox(height: 12),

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
                              const SizedBox(width: 12),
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
                          const SizedBox(height: 24),

                          // ---------------------------------------------------
                          // VI. Site / Land Plan & Building Plan (Exact from Image 3)
                          // ---------------------------------------------------
                          _buildSectionTitle(
                            'VI. Site / Land Plan & Building Plan',
                            isDark,
                          ),
                          const SizedBox(height: 10),

                          // 1. Site / Land Plan Card
                          Text(
                            'Site / Land Plan [Road & Shape sketch / diagram]',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Colors.grey[300]
                                  : const Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 8),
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
                          const SizedBox(height: 14),

                          // 2. Building Plan Card
                          Text(
                            'Building Plan [Floor Layout sketch / diagram]',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Colors.grey[300]
                                  : const Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 8),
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
                          const SizedBox(height: 24),

                          // ---------------------------------------------------
                          // VII. Site Photos & Inspection Uploads (Image 4 exact)
                          // ---------------------------------------------------
                          _buildSectionTitle(
                            'VII. Site Photos & Inspection Uploads',
                            isDark,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '* Take photos or upload images from gallery for all required views',
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark
                                  ? Colors.grey[400]
                                  : const Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 12),

                          ..._inspectionPhotoSlots.map(
                            (slot) => _buildInspectionPhotoCard(slot, isDark),
                          ),
                          if (_currentStage < 4) ...[
                            const SizedBox(height: 14),

                            // Blue Guidance Banner (from Image 4)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1E40AF),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                'Please review the inspection details below and tap "Submit Inspection Report"',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),

                          // ---------------------------------------------------
                          // VIII. Remarks & Observations (Exact from Image 3 & 4)
                          // ---------------------------------------------------
                          _buildSectionTitle(
                            'VIII. Remarks & Observations',
                            isDark,
                          ),
                          const SizedBox(height: 12),

                          _buildFormTextField(
                            'Remarks, if any',
                            _remarksIfAnyController,
                            isDark,
                            placeholder: 'Any general remarks observed during the site inspection',
                            maxLines: 3,
                          ),
                          const SizedBox(height: 14),

                          _buildFormTextField(
                            'Property Observations',
                            _propertyObservationsController,
                            isDark,
                            placeholder: 'Physical observations of the site, neighborhood, high-tension lines, etc.',
                            maxLines: 3,
                          ),
                          const SizedBox(height: 14),

                          _buildFormTextField(
                            'Valuation-Related Observations',
                            _valuationObservationsController,
                            isDark,
                            placeholder: 'Prevailing market rates, comparable sales, deviations...',
                            maxLines: 3,
                          ),
                          const SizedBox(height: 24),

                          // ---------------------------------------------------
                          // Additional Evidence Upload Section
                          // ---------------------------------------------------
                          _buildSectionTitle(
                            'Additional Evidence & Documents',
                            isDark,
                          ),
                          const SizedBox(height: 10),

                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF1E293B)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isDark
                                    ? const Color.fromRGBO(255, 255, 255, 0.08)
                                    : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Column(
                              children: [
                                // Upload Evidence Dotted Card
                                InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: _isFormLocked
                                      ? null
                                      : _showUploadEvidenceModal,
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 22,
                                      horizontal: 16,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(0xFF334155)
                                          : const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(12),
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
                                          size: 28,
                                          color: _isFormLocked
                                              ? const Color(0xFF94A3B8)
                                              : const Color(0xFF1E40AF),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          _isFormLocked
                                              ? 'Evidence uploads locked'
                                              : 'Upload evidence',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: _isFormLocked
                                                ? const Color(0xFF64748B)
                                                : const Color(0xFF1E40AF),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Photos, videos, audio and documents — sorted automatically',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: isDark
                                                ? Colors.grey[400]
                                                : const Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),

                                // Evidence Badges Row (from Image 3 & 4)
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      // Evidence min requirement pill
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _evidenceList.isNotEmpty
                                              ? const Color(0xFFDCFCE7)
                                              : const Color(0xFFFEE2E2),
                                          borderRadius: BorderRadius.circular(
                                            12,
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
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.bold,
                                            color: _evidenceList.isNotEmpty
                                                ? AppColors.completedGreen
                                                : AppColors.reworkRed,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      _buildEvidenceChip(
                                        'Photos: ${_evidenceList.where((e) => e.type == 'Photo').length}',
                                        isDark,
                                      ),
                                      const SizedBox(width: 6),
                                      _buildEvidenceChip(
                                        'Videos: ${_evidenceList.where((e) => e.type == 'Video').length}',
                                        isDark,
                                      ),
                                      const SizedBox(width: 6),
                                      _buildEvidenceChip(
                                        'Audio: ${_evidenceList.where((e) => e.type == 'Audio').length}',
                                        isDark,
                                      ),
                                      const SizedBox(width: 6),
                                      _buildEvidenceChip(
                                        'Property Documents: ${_evidenceList.where((e) => e.type == 'Document').length}',
                                        isDark,
                                      ),
                                      const SizedBox(width: 6),
                                      _buildEvidenceChip(
                                        'Supporting Documents: 0',
                                        isDark,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // Uploaded Evidence List Items with real thumbnails
                                if (_evidenceList.isNotEmpty) ...[
                                  ..._evidenceList.map((item) {
                                    final hasFile =
                                        item.filePath != null &&
                                        File(item.filePath!).existsSync();
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 6),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? const Color(0xFF334155)
                                            : const Color(0xFFEFF6FF),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        children: [
                                          if (hasFile && item.type == 'Photo')
                                            GestureDetector(
                                              onTap: () =>
                                                  _showImagePreviewDialog(
                                                    item.filePath!,
                                                    item.name,
                                                  ),
                                              child: ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                                child: Image.file(
                                                  File(item.filePath!),
                                                  width: 32,
                                                  height: 32,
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
                                                  : (item.type == 'Document'
                                                        ? Icons
                                                              .description_outlined
                                                        : Icons.attach_file),
                                              size: 18,
                                              color: const Color(0xFF1E40AF),
                                            ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: InkWell(
                                              onTap: hasFile
                                                  ? () {
                                                      if (item.type ==
                                                          'Photo') {
                                                        _showImagePreviewDialog(
                                                          item.filePath!,
                                                          item.name,
                                                        );
                                                      } else {
                                                        _showMediaInfoDialog(
                                                          item,
                                                        );
                                                      }
                                                    }
                                                  : null,
                                              child: Text(
                                                '${item.name} (${item.size}) · ${item.time}',
                                                style: const TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: Color(0xFF1E40AF),
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            icon: Icon(
                                              Icons.close_rounded,
                                              size: 16,
                                              color: _isFormLocked
                                                  ? Colors.grey
                                                  : Colors.red,
                                            ),
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            onPressed: _isFormLocked
                                                ? null
                                                : () {
                                                    setState(() {
                                                      _evidenceList.removeWhere(
                                                        (e) => e.id == item.id,
                                                      );
                                                    });
                                                  },
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                ],

                                const SizedBox(height: 6),
                                Text(
                                  'Files stay on this device for the demo — they are not uploaded to a server.',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontStyle: FontStyle.italic,
                                    color: isDark
                                        ? Colors.grey[500]
                                        : AppColors.textLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),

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
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                      side: const BorderSide(
                                        color: Color(0xFFCBD5E1),
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.save_outlined,
                                      size: 18,
                                    ),
                                    label: const Text(
                                      'Save Draft',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 2,
                                  child: ElevatedButton.icon(
                                    onPressed: _submitInspectionForm,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF1E40AF),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      elevation: 0,
                                    ),
                                    icon: const Icon(
                                      Icons.send_rounded,
                                      size: 18,
                                    ),
                                    label: const Text(
                                      'Submit Inspection Report',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13.5,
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
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF78350F)
                                            .withValues(alpha: 0.25)
                                      : const Color(0xFFFFFBEB),
                                  borderRadius: BorderRadius.circular(10),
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
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Completed — Editable for 1 hour ($_remainingEditLabel)',
                                        style: TextStyle(
                                          color: isDark
                                              ? const Color(0xFFFDE68A)
                                              : const Color(0xFF92400E),
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: _saveCompletedEdits,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF1E40AF),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    elevation: 0,
                                  ),
                                  icon: const Icon(
                                    Icons.save_as_rounded,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'Update Inspection Report',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ),
                              ),
                            ] else
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF064E3B)
                                            .withValues(alpha: 0.35)
                                      : const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(10),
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
                                    const Icon(
                                      Icons.verified_rounded,
                                      color: AppColors.completedGreen,
                                      size: 22,
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        'Inspection Report Finalized & Locked (1 hr window ended)',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: isDark
                                              ? const Color(0xFF6EE7B7)
                                              : AppColors.completedGreen,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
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
              const SizedBox(height: 32),
            ],
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Helper Widgets: Headings & Fields
  // ---------------------------------------------------------------------------
  Widget _buildSectionTitle(String title, bool isDark) {
    return Container(
      padding: const EdgeInsets.only(bottom: 6),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Color(0xFF1E40AF), width: 1.8),
        ),
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1E40AF),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label, bool isDark) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 12,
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
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          enabled: !_isFormLocked,
          maxLines: maxLines,
          keyboardType: keyboardType,
          style: const TextStyle(fontSize: 12.5),
          decoration: InputDecoration(
            hintText: placeholder,
            hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
            isDense: true,
            filled: true,
            fillColor: isDark
                ? const Color(0xFF334155)
                : const Color(0xFFF8FAFC),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 9,
            ),
            suffixIcon: suffixIcon != null
                ? InkWell(
                    onTap: onSuffixTap,
                    child: Icon(
                      suffixIcon,
                      size: 18,
                      color: onSuffixTap == null
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF1E40AF),
                    ),
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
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

  Widget _buildEvidenceChip(String label, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (subtitle != null) ...[
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.grey[300] : const Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E40AF),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFCCFBF1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  tag,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F766E),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: onDraw,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E40AF),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.edit_outlined, size: 15),
                label: const Text(
                  'Draw Sketch',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: onUpload,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  side: BorderSide(
                    color: onUpload == null
                        ? const Color(0xFFCBD5E1)
                        : const Color(0xFF64748B),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: Icon(
                  Icons.upload_file_outlined,
                  size: 15,
                  color: onUpload == null
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                ),
                label: Text(
                  'Upload Diagram',
                  style: TextStyle(
                    fontSize: 12,
                    color: onUpload == null
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Plan Preview Box with ===== ROAD =====
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF1E293B)
                        : const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: const Color(0xFF86EFAC)),
                  ),
                  child: const Text(
                    '===== ROAD =====',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF15803D),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (filePath != null && File(filePath).existsSync()) ...[
                  GestureDetector(
                    onTap: () => _showImagePreviewDialog(filePath, title),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Image.file(
                            File(filePath),
                            height: 130,
                            width: double.infinity,
                            fit: BoxFit.contain,
                          ),
                          Positioned(
                            bottom: 6,
                            right: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0x99000000),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.zoom_in,
                                    color: Colors.white,
                                    size: 12,
                                  ),
                                  SizedBox(width: 3),
                                  Text(
                                    'Preview',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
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
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.completedGreen,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          planName ?? 'Diagram uploaded',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11,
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
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      height: 130,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                        borderRadius: BorderRadius.circular(8),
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
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.completedGreen,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        planName ?? 'Hand-drawn sketch attached',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.completedGreen,
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  Text(
                    'No plan sketch or diagram attached yet\nDraw sketch on canvas or upload layout image above',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5,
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
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 2.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 18,
                height: 18,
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
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF1E40AF),
                          ),
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 8),
              Text(
                type,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.white70 : const Color(0xFF1E293B),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            buildRadioItem('Tar'),
            const SizedBox(width: 22),
            buildRadioItem('Mud'),
            const SizedBox(width: 22),
            buildRadioItem('Concrete'),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            buildRadioItem('Paver Block'),
            const SizedBox(width: 22),
            buildRadioItem('Others'),
          ],
        ),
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
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 2.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 18,
                height: 18,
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
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF1E40AF),
                          ),
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  type,
                  style: TextStyle(
                    fontSize: 12.5,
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
            const SizedBox(width: 10),
            Expanded(child: buildRadioItem('Shop')),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(child: buildRadioItem('Flat / Apartment')),
            const SizedBox(width: 10),
            Expanded(child: buildRadioItem('Vacant Land')),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(child: buildRadioItem('Agri')),
            const SizedBox(width: 6),
            Expanded(child: buildRadioItem('Office')),
            const SizedBox(width: 6),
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
        borderRadius: BorderRadius.circular(14),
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
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.1),
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(14), child: child),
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
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
      vertical: 12.0,
      horizontal: 10.0,
    ),
    double fontSize = 10.5,
  }) {
    return Padding(
      padding: padding,
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: fontSize,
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
      padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 7.0),
      child: SizedBox(
        height: 40,
        child: TextField(
          controller: controller,
          enabled: !_isFormLocked,
          keyboardType: keyboardType,
          style: TextStyle(
            fontWeight: fontWeight,
            fontSize: 11.5,
            color: isDark ? Colors.white : const Color(0xFF1E293B),
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: hintText,
            hintStyle: TextStyle(
              fontSize: 11.5,
              color: isDark ? Colors.grey[500] : const Color(0xFF94A3B8),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 10,
            ),
            filled: true,
            fillColor: fillColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: borderColor, width: 1),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: borderColor, width: 1),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFE2E8F0),
                width: 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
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
      padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 7.0),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        decoration: BoxDecoration(
          color: _isFormLocked
              ? (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9))
              : (isDark ? const Color(0xFF334155) : Colors.white),
          borderRadius: BorderRadius.circular(10),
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
      padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4.0),
      child: Center(
        child: Material(
          color: enabled
              ? (isDark
                    ? const Color(0xFF7F1D1D).withValues(alpha: 0.35)
                    : const Color(0xFFFEF2F2))
              : (isDark
                    ? const Color(0xFF334155).withValues(alpha: 0.4)
                    : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 34,
              height: 34,
              child: Icon(
                Icons.delete_outline_rounded,
                size: 17,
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
      columnWidths: const {
        0: FixedColumnWidth(88),
        1: FixedColumnWidth(218),
        2: FixedColumnWidth(185),
        3: FixedColumnWidth(54),
      },
      headerCells: [
        _buildTableHeaderCell('FLOOR'),
        _buildTableHeaderCell('OCCUPIED BY'),
        _buildTableHeaderCell('TENANT DETAILS'),
        _buildTableHeaderCell(
          '',
          padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 4.0),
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
                borderRadius: BorderRadius.circular(12),
                menuMaxHeight: 320,
                elevation: 8,
                hint: Text(
                  'Select',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: isDark ? Colors.grey[400] : const Color(0xFF94A3B8),
                  ),
                ),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white : const Color(0xFF1E293B),
                ),
                isExpanded: true,
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: hasSelection ? const Color(0xFF64748B) : Colors.grey,
                ),
                dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                items: const [
                  DropdownMenuItem(
                    value: 'Self',
                    child: Text('Self', style: TextStyle(fontSize: 12)),
                  ),
                  DropdownMenuItem(
                    value: 'Tenants',
                    child: Text('Tenants', style: TextStyle(fontSize: 12)),
                  ),
                  DropdownMenuItem(
                    value: 'Both (Owner & Tenant)',
                    child: Text(
                      'Both (Owner & Tenant)',
                      style: TextStyle(fontSize: 12),
                      softWrap: false,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'Vacant',
                    child: Text('Vacant', style: TextStyle(fontSize: 12)),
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
      columnWidths: const {
        0: FixedColumnWidth(96), // FLOOR (editable)
        1: FixedColumnWidth(155), // ROOF & HEIGHT
        2: FixedColumnWidth(148), // FLOORING
        3: FixedColumnWidth(114), // Y.O.C. / AGE
        4: FixedColumnWidth(164), // CONDITION OF BUILDING
        5: FixedColumnWidth(184), // TYPE (1BHK / 2BHK / 3BHK)
        6: FixedColumnWidth(215), // WORK COMPLETED / CURRENT STATUS
        7: FixedColumnWidth(100), // AREA
        8: FixedColumnWidth(54), // Action / Delete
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
          padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 4.0),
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
                borderRadius: BorderRadius.circular(12),
                menuMaxHeight: 320,
                elevation: 8,
                hint: Text(
                  'Select',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: isDark ? Colors.grey[400] : const Color(0xFF94A3B8),
                  ),
                ),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white : const Color(0xFF1E293B),
                ),
                isExpanded: true,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: Colors.grey,
                ),
                dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                items: const [
                  DropdownMenuItem(
                    value: 'Good',
                    child: Text('Good', style: TextStyle(fontSize: 12)),
                  ),
                  DropdownMenuItem(
                    value: 'Average',
                    child: Text('Average', style: TextStyle(fontSize: 12)),
                  ),
                  DropdownMenuItem(
                    value: 'Poor',
                    child: Text('Poor', style: TextStyle(fontSize: 12)),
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
                borderRadius: BorderRadius.circular(12),
                menuMaxHeight: 320,
                elevation: 8,
                hint: Text(
                  'Select',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: isDark ? Colors.grey[400] : const Color(0xFF94A3B8),
                  ),
                ),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white : const Color(0xFF1E293B),
                ),
                isExpanded: true,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: Colors.grey,
                ),
                dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                items: const [
                  DropdownMenuItem(
                    value: '1BHK',
                    child: Text('1BHK', style: TextStyle(fontSize: 12)),
                  ),
                  DropdownMenuItem(
                    value: '2BHK',
                    child: Text('2BHK', style: TextStyle(fontSize: 12)),
                  ),
                  DropdownMenuItem(
                    value: '3BHK',
                    child: Text('3BHK', style: TextStyle(fontSize: 12)),
                  ),
                  DropdownMenuItem(
                    value: '4BHK',
                    child: Text('4BHK', style: TextStyle(fontSize: 12)),
                  ),
                  DropdownMenuItem(
                    value: 'Shop / Office',
                    child: Text(
                      'Shop / Office',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'Others',
                    child: Text('Others', style: TextStyle(fontSize: 12)),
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
                borderRadius: BorderRadius.circular(12),
                menuMaxHeight: 320,
                elevation: 8,
                hint: Text(
                  'Select Status',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: isDark ? Colors.grey[400] : const Color(0xFF94A3B8),
                  ),
                ),
                isExpanded: true,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: AntColors.primary,
                ),
                dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                items: _workCompletedOptions.map((opt) {
                  return DropdownMenuItem<String>(
                    value: opt,
                    child: Text(
                      opt,
                      style: TextStyle(
                        fontSize: 11.5,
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
      scrollable: false,
      columnWidths: const {
        0: FlexColumnWidth(1.25),
        1: FlexColumnWidth(1.7),
        2: FlexColumnWidth(1.95),
        3: FlexColumnWidth(0.55),
      },
      headerCells: [
        _buildTableHeaderCell(
          'DIRECTION',
          padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 8.0),
        ),
        _buildTableHeaderCell(
          'MEASUREMENT (FT OR M)',
          padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 8.0),
        ),
        _buildTableHeaderCell(
          'BOUNDARIES / DETAILS',
          padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 8.0),
        ),
        _buildTableHeaderCell(
          '',
          padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 2.0),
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
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 18,
                height: 18,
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
                    ? const Icon(Icons.check, size: 12, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 11.5,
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
        const SizedBox(width: 8),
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
        borderRadius: BorderRadius.circular(12.0),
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
              top: const Radius.circular(12.0),
              bottom: isExpanded ? Radius.zero : const Radius.circular(12.0),
            ),
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 14.0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : AntColors.textPrimary,
                    ),
                  ),
                  AnimatedRotation(
                    turns: isExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOutCubic,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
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
              padding: const EdgeInsets.all(16.0),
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
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.grey[400] : const Color(0xFF6B7280),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.white : const Color(0xFF1F2937),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (actionText != null) ...[
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: onAction,
                    child: Text(
                      actionText,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF1E40AF),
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
          size: 18,
          color: isDark ? Colors.grey[400] : AppColors.textSecondary,
        ),
        const SizedBox(width: 8),
        Text(
          fileName,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : AppColors.textPrimary,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[800] : const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            badge,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: isDark ? Colors.grey[300] : AppColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}

const appName = 'CTS Hydraulic Cylinder Inspection App';
const pdfReportTitle =
    'CTS Hydraulic Cylinder Inspection Report with Failure Analysis';
const appStorageFolderName = 'cts_hydraulic_cylinder';
const logoAssetPath = 'assets/logo/cts_logo.png';

const standardPossibleCauses = <String>[
  'Contaminated hydraulic oil',
  'Excessive operating pressure',
  'Misalignment',
  'Poor lubrication',
  'Shock loading',
  'Seal deterioration',
  'Improper installation',
];

const standardRepairRecommendations = <String>[
  'Replace seal kit',
  'Re-chrome rod',
  'Polish rod surface',
  'Replace piston wear rings',
  'Hone cylinder barrel',
  'Replace damaged components',
  'Flush hydraulic system',
  'Replace hydraulic filters',
];

const standardPreventativeRecommendations = <String>[
  'Maintain hydraulic oil cleanliness to ISO standards.',
  'Replace filters at recommended service intervals.',
  'Conduct regular oil analysis and contamination monitoring.',
  'Inspect rod chrome condition periodically.',
  'Avoid pressure spikes and shock loading conditions.',
  'Ensure proper cylinder alignment during installation.',
  'Implement scheduled preventative maintenance inspections.',
];

const photoPromptLabels = <String, String>{
  'overall_cylinder_condition': 'Overall cylinder condition',
  'rod_surface_damage': 'Rod surface damage',
  'barrel_scoring': 'Barrel scoring',
  'seal_failure': 'Seal failure',
  'piston_wear': 'Piston wear',
};

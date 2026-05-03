import os
import re

base = r'c:\Chit_prime_v1-version-2\Documents\MCA_TAM\Mca_year1\sem-1\HTML\MAD_PROJ\chitprime_app\lib'

# Unused imports to remove per file (relative to base)
unused_imports = {
    r'admin_features\admin_dashboard\screens\admin_main_screen.dart': [
        "import '../../user_management/providers/user_management_provider.dart';",
        "import '../../reports/providers/reports_provider.dart';",
        "import '../../settings/providers/settings_provider.dart';",
    ],
    r'admin_features\admin_dashboard\screens\tabs\reports_tab.dart': [
        "import '../../../../core/widgets/app_button.dart';",
    ],
    r'admin_features\admin_dashboard\screens\tabs\settings_tab.dart': [
        "import '../../../../core/widgets/common_widgets.dart';",
    ],
    r'features\auth\screens\login_screen.dart': [
        "import 'package:go_router/go_router.dart';",
        "import '../../../core/constants/app_routes.dart';",
    ],
    r'features\auth\screens\otp_screen.dart': [
        "import '../../../core/constants/app_colors.dart';",
    ],
    r'features\auth\screens\register_screen.dart': [
        "import 'package:flutter/services.dart';",
    ],
    r'features\credit_score\screens\credit_score_screen.dart': [
        "import '../../../core/utils/app_utils.dart';",
    ],
    r'features\groups\screens\group_detail_screen.dart': [
        "import '../../../core/constants/app_routes.dart';",
    ],
    r'features\profile\screens\edit_profile_screen.dart': [
        "import '../../../core/constants/app_colors.dart';",
    ],
}

fixed_files = 0

for root, dirs, files in os.walk(base):
    for fname in files:
        if not fname.endswith('.dart'):
            continue
        fpath = os.path.join(root, fname)
        rel = fpath[len(base)+1:]
        
        with open(fpath, 'r', encoding='utf-8') as f:
            content = f.read()
        
        original = content
        
        # 1. Fix withOpacity -> withValues(alpha:)
        content = re.sub(r'\.withOpacity\(([^)]+)\)', r'.withValues(alpha: \1)', content)
        
        # 2. Fix deprecated background: in ColorScheme
        content = re.sub(r'(\s+)background:\s*AppColors\.background,', r'\1surface: AppColors.background,', content)
        
        # 3. Fix activeColor -> activeThumbColor on Switch/Slider
        content = re.sub(r'\bactiveColor:', 'activeThumbColor:', content)
        
        # 4. Remove unused imports for this file
        if rel in unused_imports:
            for imp in unused_imports[rel]:
                content = content.replace(imp + '\n', '')
                content = content.replace(imp + '\r\n', '')
        
        # 5. Fix string concatenation: formatCurrency(...) + '/mo' -> '${formatCurrency(...)}/mo'
        content = re.sub(
            r"(AppUtils\.formatCurrency\([^)]+\))\s*\+\s*'/mo'",
            r"'\${\1}/mo'",
            content
        )
        
        if content != original:
            with open(fpath, 'w', encoding='utf-8') as f:
                f.write(content)
            fixed_files += 1
            print(f'Fixed: {rel}')

print(f'\nTotal files fixed: {fixed_files}')

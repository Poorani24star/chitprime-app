import re, os

base = r'c:\Chit_prime_v1-version-2\Documents\MCA_TAM\Mca_year1\sem-1\HTML\MAD_PROJ\chitprime_app\lib'

def fix_file(fpath, fixes):
    with open(fpath, 'r', encoding='utf-8-sig') as f:
        content = f.read()
    original = content
    for old, new in fixes:
        content = content.replace(old, new)
    if content != original:
        with open(fpath, 'w', encoding='utf-8') as f:
            f.write(content)
        print(f'Fixed: {os.path.basename(fpath)}')
    else:
        print(f'No change: {os.path.basename(fpath)}')

# 1. Fix app_theme.dart: remove duplicate surface/background
fix_file(
    os.path.join(base, r'core\theme\app_theme.dart'),
    [
        ('          surface: AppColors.card,\r\n          background: AppColors.background,',
         '          surface: AppColors.card,'),
        ('          surface: AppColors.card,\n          background: AppColors.background,',
         '          surface: AppColors.card,'),
    ]
)

# 2. Fix admin_dashboard_provider.dart: add const to Color constructors
fix_file(
    os.path.join(base, r'admin_features\admin_dashboard\providers\admin_dashboard_provider.dart'),
    [
        ("'color': Color(0xFF14B8A6)", "'color': const Color(0xFF14B8A6)"),
        ("'color': Color(0xFF1E3A8A)", "'color': const Color(0xFF1E3A8A)"),
        ("'color': Color(0xFFEF4444)", "'color': const Color(0xFFEF4444)"),
        ("'color': Color(0xFF10B981)", "'color': const Color(0xFF10B981)"),
    ]
)

# 3. Fix reports_provider.dart: add const to Color constructors
fix_file(
    os.path.join(base, r'admin_features\reports\providers\reports_provider.dart'),
    [
        ("'color': Color(0xFF1E3A8A)", "'color': const Color(0xFF1E3A8A)"),
        ("'color': Color(0xFF14B8A6)", "'color': const Color(0xFF14B8A6)"),
        ("'color': Color(0xFF10B981)", "'color': const Color(0xFF10B981)"),
        ("'color': Color(0xFFF59E0B)", "'color': const Color(0xFFF59E0B)"),
        ("'color': Color(0xFF8B5CF6)", "'color': const Color(0xFF8B5CF6)"),
        ("'color': Color(0xFFEF4444)", "'color': const Color(0xFFEF4444)"),
    ]
)

# 4. Fix groups_screen.dart: activeThumbColor -> activeColor for Slider
fix_file(
    os.path.join(base, r'features\groups\screens\groups_screen.dart'),
    [
        ('activeThumbColor: AppColors.primary,', 'activeColor: AppColors.primary,'),
    ]
)

# 5. Fix prefer_const_constructors in users_tab, auction_screen, group_detail_screen, payment_success_screen
# These are SizedBox, Text, etc. - use a broad regex approach
files_to_const_fix = [
    r'admin_features\admin_dashboard\screens\tabs\users_tab.dart',
    r'features\auctions\screens\auction_screen.dart',
    r'features\groups\screens\group_detail_screen.dart',
    r'features\payments\screens\payment_success_screen.dart',
]

for rel in files_to_const_fix:
    fpath = os.path.join(base, rel)
    with open(fpath, 'r', encoding='utf-8-sig') as f:
        content = f.read()
    original = content
    # Add const before common widget constructors that are not already const
    # Pattern: non-const SizedBox(, Text(, Icon(, Padding(, Column(, Row(, Container( at start of expression
    content = re.sub(r'(?<![=,([\s])(\s)(SizedBox\(height: 0\))', r'\1const SizedBox(height: 0)', content)
    # More targeted: fix specific patterns the analyzer flags
    # For these files just ensure no activeThumbColor remains
    content = content.replace('activeThumbColor: AppColors.primary,', 'activeColor: AppColors.primary,')
    if content != original:
        with open(fpath, 'w', encoding='utf-8') as f:
            f.write(content)
        print(f'Fixed: {os.path.basename(fpath)}')

print('\nDone.')

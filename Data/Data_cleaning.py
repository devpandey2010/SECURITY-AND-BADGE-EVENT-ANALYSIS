import pandas as pd
import os

# ─────────────────────────────────────────────────────────────
# PATHS
# ─────────────────────────────────────────────────────────────
RAW_FILE = r"C:\Users\BIT\OneDrive\Desktop\Data and Business analyst\SECURITY AND BADGE EVENT ANALYSIS\Data\Raw_Data\Access Denied, Granted and Other Badge Events_1-May-2026.csv"

OUTPUT_DIR = r"C:\Users\BIT\OneDrive\Desktop\Data and Business analyst\SECURITY AND BADGE EVENT ANALYSIS\Data\Cleaned_Data"

OUTPUT_FILE = os.path.join(OUTPUT_DIR, "badge_events_clean.csv")

# Auto-create Cleaned_Data folder if it doesn't exist
os.makedirs(OUTPUT_DIR, exist_ok=True)
print(f"Output folder ready: {OUTPUT_DIR}")

# ─────────────────────────────────────────────────────────────
# STEP 1 — READ RAW FILE
# ─────────────────────────────────────────────────────────────
print("\nReading raw file...")
rows = []
skipped = 0

with open(RAW_FILE, encoding='utf-8', errors='replace') as f:
    for line in f:
        parts = line.strip().split(',')
        if len(parts) >= 12:
            rows.append({
                'Date'        : parts[7].strip(),
                'Time'        : parts[8].strip(),
                'Device'      : parts[9].strip(),
                'Event'       : parts[10].strip(),
                'CardholderID': parts[11].strip()
            })
        else:
            skipped += 1

print(f"  Rows parsed : {len(rows):,}")
print(f"  Rows skipped (too short): {skipped:,}")

df = pd.DataFrame(rows)

# ─────────────────────────────────────────────────────────────
# STEP 2 — DATETIME PARSING
# ─────────────────────────────────────────────────────────────
print("\nParsing datetime...")
df['Datetime'] = pd.to_datetime(
    df['Date'] + ' ' + df['Time'],
    format='%m-%d-%Y %I:%M:%S%p',
    errors='coerce'
)

invalid_dt = df['Datetime'].isna().sum()
print(f"  Invalid datetime rows (will be dropped): {invalid_dt:,}")

# Drop rows where datetime couldn't be parsed
df = df.dropna(subset='Datetime')
print(f"  Rows remaining after datetime clean: {len(df):,}")

# ─────────────────────────────────────────────────────────────
# STEP 3 — TIME COMPONENTS
# ─────────────────────────────────────────────────────────────
df['Hour']       = df['Datetime'].dt.hour
df['Minute']     = df['Datetime'].dt.minute
df['TimeSlot30'] = (
    df['Hour'].astype(str).str.zfill(2) + ':' +
    (df['Minute'] // 30 * 30).astype(str).str.zfill(2)
)

# ─────────────────────────────────────────────────────────────
# STEP 4 — DEVICE PARSING (Zone, Door, Reader, Description)
# ─────────────────────────────────────────────────────────────
def parse_device(d):
    """
    Device format: JSR-LTG-D27-CR1-Tripod_10_Entry
    Index:          0    1    2    3   4+
    """
    parts = d.split('-')
    if len(parts) >= 5:
        zone  = parts[1]
        door  = parts[2]
        reader = parts[3]
        desc  = '-'.join(parts[4:])
        return zone, door, reader, desc
    elif len(parts) == 4:
        return parts[1], parts[2], parts[3], ''
    else:
        return 'Unknown', '', '', d

df[['Zone', 'Door', 'Reader', 'DeviceDesc']] = (
    df['Device'].apply(lambda x: pd.Series(parse_device(x)))
)

# Flag unknown zone rows
unknown_zones = (df['Zone'] == 'Unknown').sum()
if unknown_zones > 0:
    print(f"\n  Warning: {unknown_zones:,} rows have unrecognised device format → Zone = 'Unknown'")

# ─────────────────────────────────────────────────────────────
# STEP 5 — DIRECTION (Entry / Exit / Other)
# ─────────────────────────────────────────────────────────────
def get_direction(desc):
    if 'Entry' in desc:
        return 'Entry'
    elif 'Exit' in desc:
        return 'Exit'
    else:
        return 'Other'

df['Direction'] = df['DeviceDesc'].apply(get_direction)

# ─────────────────────────────────────────────────────────────
# STEP 6 — ACCESS POINT TYPE
# ─────────────────────────────────────────────────────────────
def access_type(desc):
    if '4_Wheeler' in desc:
        return '4-Wheeler'
    elif '2_Wheeler' in desc:
        return '2-Wheeler'
    elif 'Turnstile' in desc or 'Tripod' in desc:
        return 'Turnstile_Tripod'
    else:
        return 'Other'

df['AccessPointType'] = df['DeviceDesc'].apply(access_type)

# ─────────────────────────────────────────────────────────────
# STEP 7 — ACCESS RESULT AND DENIAL REASON
# ─────────────────────────────────────────────────────────────
df['AccessResult'] = df['Event'].apply(
    lambda x: 'Granted' if 'Granted' in x else 'Denied'
)

df['DenialReason'] = df['Event'].apply(
    lambda x: None if 'Granted' in x else x
)

# ─────────────────────────────────────────────────────────────
# STEP 8 — SHIFT CLASSIFICATION
# ─────────────────────────────────────────────────────────────
def get_shift(h):
    if 6 <= h < 14:
        return 'Morning (6am-2pm)'
    elif 14 <= h < 22:
        return 'Afternoon (2pm-10pm)'
    else:
        return 'Night (10pm-6am)'

df['Shift'] = df['Hour'].apply(get_shift)

# ─────────────────────────────────────────────────────────────
# STEP 9 — AFTER HOURS FLAG
# ─────────────────────────────────────────────────────────────
df['IsAfterHours'] = df['Hour'].apply(
    lambda h: 1 if (h < 6 or h >= 22) else 0
)

# ─────────────────────────────────────────────────────────────
# STEP 10 — CARDHOLDER ID CLEAN
# ─────────────────────────────────────────────────────────────
df['CardholderID'] = df['CardholderID'].astype(str).str.strip()

# ─────────────────────────────────────────────────────────────
# STEP 11 — SELECT FINAL COLUMNS & EXPORT
# ─────────────────────────────────────────────────────────────
final_cols = [
    'Datetime', 'Date', 'Time', 'Hour', 'TimeSlot30',
    'Shift', 'IsAfterHours',
    'Zone', 'Door', 'Reader', 'DeviceDesc', 'Device',
    'AccessPointType', 'Direction',
    'Event', 'AccessResult', 'DenialReason',
    'CardholderID'
]

clean = df[final_cols]

clean.to_csv(OUTPUT_FILE, index=False)

# ─────────────────────────────────────────────────────────────
# SUMMARY REPORT
# ─────────────────────────────────────────────────────────────
print("\n" + "="*55)
print("CLEANING COMPLETE")
print("="*55)
print(f"  Total clean rows exported : {len(clean):,}")
print(f"  Output file               : {OUTPUT_FILE}")
print(f"\n  AccessResult breakdown:")
print(clean['AccessResult'].value_counts().to_string())
print(f"\n  Shift breakdown:")
print(clean['Shift'].value_counts().to_string())
print(f"\n  Zone count                : {clean['Zone'].nunique()}")
print(f"  Unique CardholderIDs      : {clean['CardholderID'].nunique():,}")
print(f"  Date range                : {clean['Datetime'].min()} → {clean['Datetime'].max()}")
print(f"\n  Columns in clean file     : {list(clean.columns)}")
print("="*55)
# eFax Gem Direct Patch - Handoff Documentation

## Overview
Direct patch of the efax gem (v1.4.2) to fix date parsing errors that were causing crashes in Greenhouse applications. This approach eliminates the need for monkey patches in individual applications by fixing the issue at the gem source level.

## Problem Summary
The eFax service occasionally sends date strings in formats that differ from the expected `%m/%d/%Y %H:%M:%S` format, causing Ruby's `DateTime.strptime` method to raise `ArgumentError` exceptions in:
- Daphne, Clavel, Kamala admin interfaces when downloading fax files
- Any application using the eFax gem for inbound fax processing

## Solution Implemented
Replaced rigid date parsing in `lib/efax/inbound.rb` with robust multi-format parser that handles various date formats and provides graceful fallback.

### Files Modified
- **lib/efax/inbound.rb** - Enhanced `initialize` method and added `parse_date_safely`
- **README.md** - Updated documentation to reflect Greenhouse integration

### Technical Changes

#### 1. Enhanced Initialize Method (`lib/efax/inbound.rb:29-56`)
- Wrapped parsing in try/catch for better error handling  
- Extracted date strings before parsing
- Calls new `parse_date_safely` method for robust date handling
- Added error logging for debugging

#### 2. New `parse_date_safely` Method (`lib/efax/inbound.rb:90-113`)
Supports multiple date formats:
- `%m/%d/%Y %H:%M:%S` (Original expected: 8/14/2025 12:00:00)
- `%Y-%m-%d %H:%M:%S` (ISO format: 2025-08-14 12:00:00)  
- `%m-%d-%Y %H:%M:%S` (US dashes: 8-14-2025 12:00:00)
- `%d/%m/%Y %H:%M:%S` (European: 14/8/2025 12:00:00)
- `%Y/%m/%d %H:%M:%S` (ISO slashes: 2025/08/14 12:00:00)

**Fallback Strategy:** If all parsing attempts fail, logs error and returns `Time.now`

## Building the Patched Gem

### 1. Build the Gem
```bash
cd /home/mmasseo/efax
gem build efax.gemspec
```
This creates `efax-1.4.2.gem` file.

### 2. Install Locally (Optional for testing)
```bash
gem install efax-1.4.2.gem
```

### 3. Create Gem Server (Recommended)
```bash
# Start a local gem server
gem server --dir . --port 8808 --daemon

# Or use a simple HTTP server
python3 -m http.server 8808
```

## Integration with Greenhouse Applications

### Option 1: Local File Path (Development)
In each app's `Gemfile`:

```ruby
# Replace the existing efax gem line with:
gem 'efax', path: '/home/mmasseo/efax'
```

### Option 2: Local Gem Server
In each app's `Gemfile`:

```ruby
# Add source and specify gem
source 'http://localhost:8808' do
  gem 'efax', '1.4.2'
end
```

### Option 3: Built Gem File
In each app's `Gemfile`:

```ruby
# Use the built gem file directly
gem 'efax', path: '/home/mmasseo/efax/efax-1.4.2.gem'
```

### Option 4: GitHub Repository
If pushed to a repository:

```ruby
# Use git source
gem 'efax', git: 'https://github.com/yourusername/efax.git', branch: 'patched-version'
```

## Deployment Steps

### For Each Greenhouse Application (Daphne, Clavel, Kamala):

1. **Remove Monkey Patches** (if using Option 1-4):
   ```bash
   rm config/initializers/efax_patch.rb
   ```

2. **Update Gemfile**:
   Choose one of the integration options above and update the Gemfile

3. **Bundle Install**:
   ```bash
   bundle install
   ```

4. **Verify Installation**:
   ```bash
   bundle show efax
   # Should show your local path or patched version
   ```

5. **Restart Application**:
   ```bash
   # Development
   bundle exec rails server
   
   # Production  
   # Restart your application server
   ```

## Advantages of Direct Gem Patch

### Benefits:
- **Cleaner codebase**: No monkey patches in individual applications
- **Single source of truth**: Fix lives in the gem itself
- **Version control**: Proper gem versioning and dependency management
- **Easier maintenance**: Update once, deploy everywhere
- **Better testing**: Can test the gem directly

### Considerations:
- **Custom maintenance**: Need to maintain forked version
- **Upgrade path**: Need to merge changes when updating base gem
- **Distribution**: Need mechanism to distribute patched gem

## Testing

### Test the Patched Gem:
```bash
cd /home/mmasseo/efax

# Run existing tests
ruby -Itest test/efax_inbound_test.rb

# Test with various date formats
ruby -e "
require './lib/efax'
require 'hpricot'

# Test XML with different date formats
xml_variants = [
  '<xml><datereceived>8/14/2025 12:00:00</datereceived><requestdate>8/14/2025 12:00:00</requestdate><filecontents></filecontents><filetype>pdf</filetype><ani>5551234</ani><accountid>test</accountid><faxname>test</faxname><csid>test</csid><status>1</status><mcfid>123</mcfid><pagecount>1</pagecount><requesttype>test</requesttype></xml>',
  '<xml><datereceived>2025-08-14 12:00:00</datereceived><requestdate>2025-08-14 12:00:00</requestdate><filecontents></filecontents><filetype>pdf</filetype><ani>5551234</ani><accountid>test</accountid><faxname>test</faxname><csid>test</csid><status>1</status><mcfid>123</mcfid><pagecount>1</pagecount><requesttype>test</requesttype></xml>',
  '<xml><datereceived>invalid-date</datereceived><requestdate>invalid-date</requestdate><filecontents></filecontents><filetype>pdf</filetype><ani>5551234</ani><accountid>test</accountid><faxname>test</faxname><csid>test</csid><status>1</status><mcfid>123</mcfid><pagecount>1</pagecount><requesttype>test</requesttype></xml>'
]

xml_variants.each_with_index do |xml, i|
  begin
    efax = EFax::InboundPostRequest.new(xml)
    puts \"Test #{i+1}: SUCCESS - Dates: #{efax.date_received}, #{efax.request_date}\"
  rescue => e
    puts \"Test #{i+1}: FAILED - #{e.message}\"
  end
end
"
```

## Rollback Plan

If issues arise:

1. **Revert Gemfile changes** in affected applications
2. **Restore monkey patches** in `config/initializers/efax_patch.rb`
3. **Bundle install** to use original gem
4. **Restart applications**

## Future Maintenance

- **Monitor logs** for new date formats that may need support
- **Keep patch in sync** with upstream efax gem updates
- **Consider submitting PR** to original efax gem repository
- **Document any new issues** and solutions in this handoff

## Files Changed

```
/home/mmasseo/efax/
├── lib/efax/inbound.rb          # Main patch implementation
├── README.md                    # Updated documentation
└── efax_gem_patch_handoff.md    # This handoff document
```

## Applications Affected

**Will benefit from this patch:**
- ✅ **Daphne** - Can remove `config/initializers/efax_patch.rb`
- ✅ **Clavel** - Can remove `config/initializers/efax_patch.rb` 
- ✅ **Kamala** - Can remove `config/initializers/efax_patch.rb`
- ✅ **Bucare** - Can remove `config/initializers/efax_patch.rb`

**Not affected but can use:**
- **GH** - Has efax gem but no fax processing functionality
- **Patuju** - Has efax gem but no fax processing functionality

## Root Cause Addressed

The patch directly fixes the core issue in the eFax gem where:
1. **EFax::InboundPostRequest** constructor used rigid date parsing
2. **DateTime.strptime** would fail on unexpected formats
3. **ApplicationController crashes** when processing fax downloads
4. **Users unable to access** fax files through admin interfaces

Now the gem gracefully handles all common date formats and provides fallback behavior.
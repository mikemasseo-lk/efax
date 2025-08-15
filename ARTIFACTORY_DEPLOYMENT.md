# LK-eFax Gem - Artifactory Deployment Guide

## Overview
The `lk-efax` gem is the LendKey-patched version of the original `efax` gem with enhanced date parsing to prevent `strptime` errors in Greenhouse applications.

**Gem Details:**
- **Name**: `lk-efax`
- **Version**: `1.4.2.lendkey.1`
- **Base Version**: `efax 1.4.2`
- **Purpose**: Enhanced date parsing for eFax service integration

## Step 1: Build the Gem

```bash
cd /home/mmasseo/efax
gem build lk-efax.gemspec
```

This creates: `lk-efax-1.4.2.lendkey.1.gem`

## Step 2: Deploy to Artifactory

### Option A: Using Artifactory REST API

```bash
# Replace with your actual Artifactory details
ARTIFACTORY_URL="https://artifactory.lkeymgmt.com/artifactory"
REPO_NAME="gems"
USERNAME="your_username"
API_KEY="your_api_key"

# Upload the gem
curl -u "${USERNAME}:${API_KEY}" \
     -X PUT "${ARTIFACTORY_URL}/${REPO_NAME}/gems/lk-efax-1.4.2.lendkey.1.gem" \
     -T lk-efax-1.4.2.lendkey.1.gem
```

### Option B: Using gem push (if configured)

```bash
# If Artifactory is configured as a gem source
gem push lk-efax-1.4.2.lendkey.1.gem --host https://artifactory.lkeymgmt.com/artifactory/api/gems/gems/
```

### Option C: Web UI Upload

1. Navigate to Artifactory web interface
2. Go to the gems repository 
3. Upload `lk-efax-1.4.2.lendkey.1.gem` through the UI

## Step 3: Update Greenhouse Applications

### Modify each app's Gemfile:

**Replace this:**
```ruby
gem 'efax', '1.4.2'
```

**With this:**
```ruby
gem 'lk-efax', '1.4.2.lendkey.1'
```

### Update require statements (if any):

The gem still provides the same `efax` module, so existing require statements work:
```ruby
require 'efax'  # Still works - no code changes needed
```

### Applications to update:
- **Daphne**: `/home/mmasseo/gitstuff/greenhouse/apps/daphne/Gemfile`
- **Clavel**: `/home/mmasseo/gitstuff/greenhouse/apps/clavel/Gemfile`
- **Kamala**: `/home/mmasseo/gitstuff/greenhouse/apps/kamala/Gemfile`
- **Bucare**: `/home/mmasseo/gitstuff/greenhouse/apps/bucare/Gemfile`

### Remove monkey patches:
```bash
# In each application directory
rm config/initializers/efax_patch.rb
```

### Bundle install:
```bash
bundle install
```

## Step 4: Verification

### Check gem installation:
```bash
bundle show lk-efax
# Should show gem from Artifactory

bundle exec ruby -e "require 'efax'; puts EFax::VERSION"
# Should output: 1.4.2.lendkey.1
```

### Test date parsing:
```bash
bundle exec rails console
```

```ruby
# Test the enhanced date parsing
xml = '<xml><datereceived>2025-08-14 12:00:00</datereceived><requestdate>invalid-date</requestdate><filecontents></filecontents><filetype>pdf</filetype><ani>5551234</ani><accountid>test</accountid><faxname>test</faxname><csid>test</csid><status>1</status><mcfid>123</mcfid><pagecount>1</pagecount><requesttype>test</requesttype></xml>'

efax = EFax::InboundPostRequest.new(xml)
puts "Success! Dates: #{efax.date_received}, #{efax.request_date}"
# Should handle both valid and invalid dates gracefully
```

## Version Management Strategy

### Current Version: `1.4.2.lendkey.1`
- **1.4.2**: Base efax gem version
- **lendkey**: LendKey patch identifier
- **1**: Patch iteration

### Future Versions:
- **Patch updates**: `1.4.2.lendkey.2`, `1.4.2.lendkey.3`, etc.
- **Base updates**: `1.4.3.lendkey.1` (if upstream efax updates to 1.4.3)

## Rollback Strategy

### If issues arise:

1. **Revert Gemfile changes**:
   ```ruby
   gem 'efax', '1.4.2'
   ```

2. **Restore monkey patches**:
   ```ruby
   # Add back to config/initializers/efax_patch.rb
   # Copy from efax_parsing_fix_handoff.md
   ```

3. **Bundle install**:
   ```bash
   bundle install
   ```

## Maintenance

### Updating the patch:

1. **Make changes** to `/home/mmasseo/efax/lib/efax/inbound.rb`
2. **Increment version** in `/home/mmasseo/efax/lib/efax/version.rb`:
   ```ruby
   VERSION = "1.4.2.lendkey.2"  # Increment patch number
   ```
3. **Rebuild gem**:
   ```bash
   gem build lk-efax.gemspec
   ```
4. **Deploy to Artifactory** (repeat Step 2)
5. **Update applications** to use new version

### Monitoring:
- **Watch application logs** for eFax date parsing messages
- **Monitor Artifactory** for download statistics
- **Track any new date formats** that need support

## Benefits of Artifactory Deployment

### ✅ Advantages:
- **Centralized distribution** across all Greenhouse applications
- **Version management** through standard gem mechanisms
- **Easy updates** via bundle update
- **Audit trail** of gem versions used
- **Integration** with existing CI/CD pipelines
- **Private hosting** within LendKey infrastructure

### ✅ Compared to local paths:
- **Production ready** (no local filesystem dependencies)
- **Scalable** across multiple servers
- **Standard workflow** (same as other gems)
- **Cacheable** by bundler
- **Deployable** via standard deployment tools

## Example Gemfile After Deployment

```ruby
source 'https://artifactory.lkeymgmt.com/artifactory/api/gems/gems/'

ruby '2.7.7'

gem 'rails', '3.2.22.38'

# Other gems...

gem 'lk-efax', '1.4.2.lendkey.1'  # LendKey patched eFax gem

# Rest of gems...
```

## Integration Test

After deployment, verify the fix works by:

1. **Start the application**
2. **Access admin interface** 
3. **Navigate to fax downloads**
4. **Download a fax file**
5. **Verify no strptime errors** in logs
6. **Check application continues working** normally

The enhanced date parsing should now handle any eFax date format gracefully without crashing the application.
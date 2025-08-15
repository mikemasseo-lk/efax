# eFax Gem Integration with Greenhouse Applications

## Step 1: Build the Patched Gem

### Build the gem file:
```bash
cd /home/mmasseo/efax
gem build efax.gemspec
```

This creates `efax-1.4.2.gem` in the current directory.

### Verify the build:
```bash
# Should show your built gem file
ls -la efax-1.4.2.gem

# Inspect gem contents
gem specification efax-1.4.2.gem
```

## Step 2: Deploy to Greenhouse Applications

### Option A: Local Path (Recommended for Development)

For each Greenhouse application (Daphne, Clavel, Kamala, Bucare):

1. **Find the current efax gem line** in `Gemfile`:
   ```ruby
   # Look for something like:
   gem 'efax', '1.4.2'
   # or
   gem 'efax'
   ```

2. **Replace with local path**:
   ```ruby
   gem 'efax', path: '/home/mmasseo/efax'
   ```

3. **Remove the monkey patch** (since it's now built into the gem):
   ```bash
   rm config/initializers/efax_patch.rb
   ```

4. **Bundle install**:
   ```bash
   bundle install
   ```

5. **Verify installation**:
   ```bash
   bundle show efax
   # Should show: /home/mmasseo/efax
   ```

### Option B: Gem Server (Recommended for Production)

1. **Start a local gem server**:
   ```bash
   cd /home/mmasseo/efax
   gem server --dir . --port 8808 --daemon
   ```

2. **Update each app's `Gemfile`**:
   ```ruby
   source 'http://localhost:8808' do
     gem 'efax', '1.4.2'
   end
   ```

3. **Follow steps 3-5 from Option A** for each app.

### Option C: Built Gem File (Alternative)

1. **Copy gem to each app** (optional):
   ```bash
   cp /home/mmasseo/efax/efax-1.4.2.gem /path/to/greenhouse/apps/daphne/vendor/gems/
   ```

2. **Update `Gemfile`**:
   ```ruby
   gem 'efax', path: './vendor/gems/efax-1.4.2.gem'
   ```

## Step 3: Test the Integration

### For each application:

1. **Check gem version and path**:
   ```bash
   cd /path/to/greenhouse/apps/daphne  # or clavel, kamala, bucare
   bundle exec ruby -e "require 'efax'; puts EFax::VERSION; puts $LOAD_PATH.grep(/efax/)"
   ```

2. **Test date parsing** (optional):
   ```bash
   bundle exec rails console
   ```
   
   In the console:
   ```ruby
   # Test with various date formats
   xml_samples = [
     '<xml><datereceived>8/14/2025 12:00:00</datereceived><requestdate>8/14/2025 12:00:00</requestdate><filecontents></filecontents><filetype>pdf</filetype><ani>5551234</ani><accountid>test</accountid><faxname>test</faxname><csid>test</csid><status>1</status><mcfid>123</mcfid><pagecount>1</pagecount><requesttype>test</requesttype></xml>',
     '<xml><datereceived>2025-08-14 12:00:00</datereceived><requestdate>2025-08-14 12:00:00</requestdate><filecontents></filecontents><filetype>pdf</filetype><ani>5551234</ani><accountid>test</accountid><faxname>test</faxname><csid>test</csid><status>1</status><mcfid>123</mcfid><pagecount>1</pagecount><requesttype>test</requesttype></xml>',
     '<xml><datereceived>invalid-date</datereceived><requestdate>bad-date</requestdate><filecontents></filecontents><filetype>pdf</filetype><ani>5551234</ani><accountid>test</accountid><faxname>test</faxname><csid>test</csid><status>1</status><mcfid>123</mcfid><pagecount>1</pagecount><requesttype>test</requesttype></xml>'
   ]

   xml_samples.each_with_index do |xml, i|
     begin
       efax = EFax::InboundPostRequest.new(xml)
       puts "Test #{i+1}: SUCCESS - Dates: #{efax.date_received}, #{efax.request_date}"
     rescue => e
       puts "Test #{i+1}: FAILED - #{e.message}"
     end
   end
   ```

3. **Start the application**:
   ```bash
   bundle exec rails server
   ```

## Step 4: Verify in Production Environment

### Test fax download functionality:

1. **Access admin interface** for the application
2. **Navigate to fax download section**
3. **Attempt to download a fax file**
4. **Verify no crashes occur** (previously would get `strptime` errors)
5. **Check application logs** for any date parsing messages

## Step 5: Applications to Update

### ✅ Applications that NEED this patch:
- **Daphne** (`/home/mmasseo/gitstuff/greenhouse/apps/daphne/`)
- **Clavel** (`/home/mmasseo/gitstuff/greenhouse/apps/clavel/`)  
- **Kamala** (`/home/mmasseo/gitstuff/greenhouse/apps/kamala/`)
- **Bucare** (`/home/mmasseo/gitstuff/greenhouse/apps/bucare/`)

### ❌ Applications that can benefit but don't need it:
- **GH** - Has efax gem but no fax processing
- **Patuju** - Has efax gem but no fax processing

## Rollback Plan

If any issues arise:

1. **Revert Gemfile changes**:
   ```ruby
   # Change back to:
   gem 'efax', '1.4.2'  # or whatever version was used before
   ```

2. **Restore monkey patch**:
   ```bash
   # Copy back from another app or from the handoff document
   cp ../bucare/config/initializers/efax_patch.rb config/initializers/
   ```

3. **Bundle install**:
   ```bash
   bundle install
   ```

4. **Restart application**

## Compatibility Verified

### Ruby Version: 2.7.7 ✅
- Gemspec specifies `required_ruby_version = '>= 2.7.0'`
- Code uses Ruby 2.7+ compatible syntax

### Rails Version: 3.2.22.38 ✅  
- Builder dependency matches exactly: `3.0.4`
- No Rails-specific dependencies that would conflict
- Uses standard Ruby libraries (DateTime, Time)

### Dependencies:
- **builder**: `3.0.4` (matches Greenhouse apps exactly)
- **hpricot**: `~> 0.8.1` (original dependency, compatible)

## Benefits of This Approach

### ✅ Advantages:
- **No monkey patches** needed in individual applications
- **Single source of truth** for the fix
- **Version controlled** through standard gem mechanisms
- **Easier maintenance** across all applications
- **Cleaner codebase** without initializer patches

### ⚠️ Considerations:
- **Local dependency** - gem lives on local filesystem
- **Manual updates** needed for upstream changes
- **Build process** required for any modifications

## Troubleshooting

### Common Issues:

1. **"Could not find gem 'efax'" error**:
   - Verify path in Gemfile is correct
   - Ensure `/home/mmasseo/efax` exists and contains gem files

2. **Builder version conflicts**:
   - Gemspec now specifies exact version `3.0.4` to match Greenhouse apps

3. **Ruby version warnings**:
   - Ensure Ruby 2.7.7 is being used
   - Check `ruby -v` in application directory

4. **Date parsing still failing**:
   - Verify monkey patch was removed from `config/initializers/`
   - Check that patched gem is actually being loaded with `bundle show efax`

### Debug Commands:

```bash
# Verify gem location
bundle show efax

# Check gem version
bundle exec ruby -e "require 'efax'; puts EFax::VERSION"

# Inspect gem methods (should show parse_date_safely)
bundle exec ruby -e "require 'efax'; puts EFax::InboundPostRequest.private_instance_methods.grep(/parse/)"

# Test in Rails console
bundle exec rails console
```
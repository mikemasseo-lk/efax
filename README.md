# efax - Patched Version for Greenhouse Applications

Ruby library for accessing [eFax Developer service](http://www.efaxdeveloper.com).

## Enhanced Date Parsing

This patched version includes robust date parsing to handle multiple date formats from the eFax service. The original gem would crash with `strptime` errors when eFax sent dates in unexpected formats. This version gracefully handles:

- `%m/%d/%Y %H:%M:%S` (Original expected format)
- `%Y-%m-%d %H:%M:%S` (ISO format) 
- `%m-%d-%Y %H:%M:%S` (US format with dashes)
- `%d/%m/%Y %H:%M:%S` (European format)
- `%Y/%m/%d %H:%M:%S` (ISO with slashes)

If date parsing fails, it logs the error and falls back to current time to prevent application crashes.

You can find eFax Developer API guides at [efaxdeveloper.com](https://secure.efaxdeveloper.com/techDocs/eFaxDeveloper_Universal_Implementation_Kit_v1.0.zip) or on [Scribd](http://www.scribd.com/doc/5382394/eFax-Developer-Universal-User-Guide-Outbound).

## Usage

### Outbound Faxes

First you need to provide your account id and credentials:

```ruby
EFax::Request.account_id = <your account id>
EFax::Request.user       = <your login>
EFax::Request.password   = <your password>
```
Sending an HTML page using eFax service is pretty simple:

```ruby
response = EFax::OutboundRequest.post(recipient_name, company_name, fax_number, subject, content)
```

See `EFax::RequestStatus` class for details on status codes.


Having ID of your request, you can get its current status:

```ruby
response = EFax::OutboundStatus.post(doc_id)
```

The status response has the following attributes:

```ruby
response.status_code
response.message          # "user friendly" status message
```

See `EFax::QueryStatus` class for details on status codes.

### Inbound Faxes

Inbound faxes work by exposing a URL that EFax can post to when it receives a fax on your account. In Greenhouse applications, this is typically handled through the Duzica gem's shared fax functionality.

**Integration with Greenhouse Apps:**

The gem integrates with Greenhouse applications through:

1. **Duzica Gem**: Provides shared fax functionality via `downloads_controller.rb` and `faxes_controller.rb`
2. **Sakura Models**: The `Fax` model creates `EFax::InboundPostRequest` objects when processing fax downloads
3. **Admin Interfaces**: Users download fax files through admin interfaces, triggering the eFax parsing

**Error Prevention:**

The patched version prevents crashes that occurred when:
- Users attempted to download fax files through admin interfaces
- The `@fax.stream` and `@fax.file` methods were called
- eFax service sent dates in unexpected formats
- Original rigid date parsing failed with `ArgumentError`

Example controller usage:

```ruby
class InboundFaxesController < AdminController
  def create
    efax = EFax::InboundPostRequest.receive_by_params(params)
    # Enhanced date parsing prevents crashes here
    Fax.create(:file => efax.file, :name => efax.name, 
               :date_received => efax.date_received, 
               :request_date => efax.request_date)
    render :text => efax.post_successful_message
  end
end
```

## Test helpers

You can generate a `EFax::InboundPostRequest` based on optional explicit fields by using a helper method `efax_inbound_post`:

In your tests:

```ruby
require "efax/helpers/inbound_helpers"

describe InboundFax do
  include EFax::Helpers::InboundHelpers

  it "should create a fax from efax data" do
    person = Person.make
    person.save
    efax = efax_inbound_post(:barcode => person.barcode_number)
    fax = InboundFax.create_from_efax!(efax)
    fax.person.should == person
  end
end
```

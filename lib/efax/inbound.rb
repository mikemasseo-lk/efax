require 'hpricot'
require 'base64'
require 'tempfile'
require 'date'

module EFax
  class InboundPostStatus
    SUCCESS = 1
  end

  class InboundPostRequest
    attr_reader :encoded_file_contents,
                :file_type,
                :ani,
                :account_id,
                :fax_name,
                :csid,
                :status,
                :mcfid,
                :page_count,
                :request_type,
                :date_received,
                :request_date,
                :barcodes,
                :barcode_pages

    alias_method :sender_fax_number, :ani

    def initialize(xml)
      begin
        doc            = Hpricot(xml)
        @encoded_file_contents = doc.at(:filecontents).inner_text
        @file_type     = doc.at(:filetype).inner_text.to_sym
        @ani           = doc.at(:ani).inner_text
        @account_id    = doc.at(:accountid).inner_text
        @fax_name      = doc.at(:faxname).inner_text
        @csid          = doc.at(:csid).inner_text
        @status        = doc.at(:status).inner_text.to_i
        @mcfid         = doc.at(:mcfid).inner_text.to_i
        @page_count    = doc.at(:pagecount).inner_text.to_i
        @request_type  = doc.at(:requesttype).inner_text
        
        # Enhanced date parsing with multiple format support
        date_received_raw = doc.at(:datereceived).inner_text
        request_date_raw = doc.at(:requestdate).inner_text
        
        @date_received = parse_date_safely(date_received_raw)
        @request_date  = parse_date_safely(request_date_raw)
        @barcodes      = doc.search("//barcode/key").map { |key| key.inner_html }
        @barcode_pages = doc.search("//barcode/AdditionalInfo/CodeLocation/PageNumber").map { |key| key.inner_html }
      rescue => e
        puts "EFax InboundPostRequest parsing failed: #{e.class}: #{e.message}"
        puts "EFax XML causing error: #{xml.inspect}"
        raise e
      end
    end

    def file_contents
      @file_contents ||= Base64.decode64(encoded_file_contents)
    end

    def file
      @file ||= begin
        if defined?(Encoding)
          file = Tempfile.new(fax_name, {:encoding => 'ascii-8bit'})
        else
          file = Tempfile.new(fax_name)
        end
        file << file_contents
        file.rewind
        file
      end
    end

    def post_successful_message
      "Post Successful"
    end

    def self.receive_by_params(params)
      receive_by_xml(params[:xml] || params["xml"])
    end

    def self.receive_by_xml(xml)
      new(xml)
    end


    private

    def parse_date_safely(date_string)
      return nil if date_string.nil? || date_string.empty?
      
      # Common date formats that eFax might send
      date_formats = [
        "%m/%d/%Y %H:%M:%S",    # Original expected format: 8/14/2025 12:00:00
        "%Y-%m-%d %H:%M:%S",    # ISO format: 2025-08-14 12:00:00  
        "%m-%d-%Y %H:%M:%S",    # US format with dashes: 8-14-2025 12:00:00
        "%d/%m/%Y %H:%M:%S",    # European format: 14/8/2025 12:00:00
        "%Y/%m/%d %H:%M:%S"     # ISO with slashes: 2025/08/14 12:00:00
      ]
      
      date_formats.each do |format|
        begin
          return datetime_to_time(DateTime.strptime("#{date_string} -08:00", "#{format} %z"))
        rescue ArgumentError, Date::Error
          next
        end
      end
      
      # If all formats fail, log the error and return current time as fallback
      puts "EFax date parsing failed for: '#{date_string}'. Using current time as fallback."
      Time.now
    end

    def datetime_to_time(datetime)
      if datetime.respond_to?(:to_time)
        datetime.to_time
      else
        d = datetime.new_offset(0)
        d.instance_eval do
          Time.utc(year, mon, mday, hour, min, sec + sec_fraction)
        end.getlocal
      end
    end
  end
end

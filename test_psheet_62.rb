#!/usr/bin/env ruby

# Test script for PsheetPdf with ProcessCoverage ID 62
# Run this in Rails console: rails runner test_psheet_62.rb

begin
  # Find process coverage record with ID 62
  process_coverage = ProcessCoverage.find(62)
  
  if process_coverage
    puts "Testing PsheetPdf with ProcessCoverage ID: #{process_coverage.id}"
    
    # Create the PDF
    pdf = PsheetPdf.new(process_coverage, ActionController::Base.new.view_context)
    
    # Save to a file
    filename = "test_psheet_62_new.pdf"
    File.open(filename, 'wb') do |file|
      file.write(pdf.render)
    end
    
    puts "PDF generated successfully: #{filename}"
    puts "File size: #{File.size(filename)} bytes"
    
    # Also save to db/uploads for comparison
    upload_filename = "db/uploads/PSHEET_62_new.pdf"
    File.open(upload_filename, 'wb') do |file|
      file.write(pdf.render)
    end
    
    puts "PDF also saved to: #{upload_filename}"
  else
    puts "ProcessCoverage with ID 62 not found in the database"
  end
rescue => e
  puts "Error generating PDF: #{e.message}"
  puts e.backtrace.first(5)
end 
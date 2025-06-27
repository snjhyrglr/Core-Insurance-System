#!/usr/bin/env ruby

# Test script for PsheetPdf
# Run this in Rails console: rails runner test_pdf.rb

begin
  # Find a process coverage record
  process_coverage = ProcessCoverage.first
  
  if process_coverage
    puts "Testing PsheetPdf with ProcessCoverage ID: #{process_coverage.id}"
    
    # Create the PDF
    pdf = PsheetPdf.new(process_coverage, ActionController::Base.new.view_context)
    
    # Save to a file
    filename = "test_psheet_#{process_coverage.id}.pdf"
    File.open(filename, 'wb') do |file|
      file.write(pdf.render)
    end
    
    puts "PDF generated successfully: #{filename}"
    puts "File size: #{File.size(filename)} bytes"
  else
    puts "No ProcessCoverage records found in the database"
  end
rescue => e
  puts "Error generating PDF: #{e.message}"
  puts e.backtrace.first(5)
end 
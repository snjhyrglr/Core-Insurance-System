class PdfGeneratorController < ApplicationController
  def generate_pdf
    @transmittal = Transmittal.find(params[:transmittal])
    @process_coverages = ProcessCoverage.where(id: @transmittal.transmittal_ors.pluck(:transmittable_id))

    pdf_service = PdfGeneratorService.new(@process_coverages, @transmittal)
    pdf_content = pdf_service.generate_pdf
    pdf_filename = "test.pdf"

    respond_to do |format|
      format.pdf do
        send_data pdf_content, filename: pdf_filename, type: 'application/pdf', disposition: 'attachment'
      end
    end
  end
end

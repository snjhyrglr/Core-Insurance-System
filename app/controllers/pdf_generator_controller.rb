class PdfGeneratorController < ApplicationController
  def generate_pdf
    @transmittal = Transmittal.find(params[:transmittal])
    @process_coverages = ProcessCoverage.where(id: @transmittal.transmittal_ors.pluck(:transmittable_id))

    # pdf_service = PdfGeneratorService.new(@process_coverages, @transmittal)
    # pdf_content = pdf_service.generate_pdf
    pdf_filename = "#{@transmittal.code}.pdf"

    respond_to do |format|
      format.pdf do
        pdf = UtransmittalPdf.new(@transmittal, @process_coverages, view_context)
        send_data pdf.render, 
        filename: pdf_filename, 
        type: 'application/pdf', 
        disposition: 'attachment'
      end
    end
  end
end

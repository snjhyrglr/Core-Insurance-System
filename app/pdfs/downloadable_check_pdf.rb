class DownloadableCheckPdf < Prawn::Document
  def initialize(check, view)
    super(top_margin: 30)
    @check = check
    @view = view
    generate_pdf
  end

  def generate_pdf
    text "Check Voucher ##{@check.voucher}", size: 20, style: :bold
    move_down 10
    text "Date: #{@check.date_voucher.strftime('%B %d, %Y')}"
    text "Payee: #{@check.payable.name}"
    text "Amount: #{@check.amount}"
    move_down 20
    text "Particulars:"
    text @check.particulars
  end
end

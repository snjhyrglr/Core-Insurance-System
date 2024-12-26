class DeniedPdf < BasePdf
  def initialize(process_coverage, batches, view)
    super(
      page_size: 'A4',
      page_layout: :portrait
    )

    @process_coverage = process_coverage
    @group_remit = @process_coverage.group_remit
    @agreement = @group_remit.agreement
    @view = view
    @batches = batches

    fonts
    page_measurements

    letterhead
    titles
    addressee

    body
    table_block
    message_block_2

    signature_block

    if @agreement.agent.present?
      cc_block
    end
  end

  def body
    # font_size(10) { text "This refers to the application of the member/s indicated below for #{@agreement.plan.name.titleize}. The Medical Examination requirement depends on the aggregate amount of active loans of the member", align: :left }
    font_size(10) do
      formatted_text = [
        { text: "This refers to the application of the member/s indicated below for ", size: 10 },
        { text: "#{@agreement.plan.name.titleize}. ", size: 10, styles: [:italic] },
        { text: "The Medical Examination requirement depends on the ", size: 10 },
        { text: "aggregate amount of active loans of the member", size: 10, styles: [:bold] }
      ]
      formatted_text(formatted_text, align: :left)
    end
    move_down 20
    font_size(10) { text "After due assessment of your documents, please be informed of our underwriting action to your member/s stated below who have been denied due to ineligibility.", align: :left }
    move_down 20
  end
end
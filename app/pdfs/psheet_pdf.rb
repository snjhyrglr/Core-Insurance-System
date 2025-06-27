class PsheetPdf < Prawn::Document
  include ActionView::Helpers::NumberHelper
  include DateHelper
  include ApplicationHelper

  def initialize(process_coverage, view_context)
    super(
      page_size: "A4",
      page_layout: :portrait,
      margin: [20, 20, 20, 20]
    )
    
    @process_coverage = process_coverage
    @view = view_context
    
    # Setup fonts
    self.font_families.update("Roboto" => {
      :normal => Rails.root.join("app/assets/fonts/Roboto/Roboto-Regular.ttf"),
      :italic => Rails.root.join("app/assets/fonts/Roboto/Roboto-Italic.ttf"),
      :bold => Rails.root.join("app/assets/fonts/Roboto/Roboto-Bold.ttf"),
      :bold_italic => Rails.root.join("app/assets/fonts/Roboto/Roboto-BoldItalic.ttf")
    })
    font "Roboto", size: 9
    
    # Page measurements
    @h = bounds.height
    @w = bounds.right
    
    generate_pdf
  end

  def generate_pdf
    header_section
    top_information_section
    count_table_section
    denied_and_summary_section
    remarks_section
    signatories_section
  end

  def header_section
    # Title
    font_size(16) { text "PROCESSING SHEET", style: :bold, align: :center }
    move_down 20
  end

  def top_information_section
    # First row: PS ID and OR details
    start_y = cursor
    
    # Left column (col-5 equivalent)
    left_width = @w * 0.42
    right_width = @w * 0.42
    gap = @w * 0.16
    
    # PS ID
    text_box "PS ID:", at: [0, start_y], width: 60, size: 10
    text_box "#{@process_coverage.id}", at: [60, start_y], width: 100, size: 10, style: :bold
    
    # Process Date
    text_box "Process Date:", at: [0, start_y - 20], width: 80, size: 10
    text_box "#{month_day_year(@process_coverage.process_date)}", at: [80, start_y - 20], width: 100, size: 10, style: :bold
    
    # Right column (OR details)
    or_x = left_width + gap
    
    # OR Number
    text_box "OR NO:", at: [or_x, start_y], width: 50, size: 10
    text_box "#{@process_coverage.get_or_number}", at: [or_x + 50, start_y], width: 100, size: 10, style: :bold
    
    # OR Date
    text_box "OR Date:", at: [or_x, start_y - 20], width: 50, size: 10
    text_box "#{month_day_year(@process_coverage.get_or_date)}", at: [or_x + 50, start_y - 20], width: 100, size: 10, style: :bold
    
    # Second row: Cooperative and Branch details
    start_y2 = start_y - 60
    
    # Cooperative - Use dynamic height calculation
    cooperative_text = "#{@process_coverage.group_remit.cooperative}"
    cooperative_height = height_of_text_box(cooperative_text, left_width - 80, 10)
    
    text_box "Cooperative:", at: [0, start_y2], width: 80, size: 10
    text_box cooperative_text, at: [80, start_y2], width: left_width - 80, size: 10, style: :bold
    
    # Address - Position based on cooperative height
    address_y = start_y2 - [cooperative_height + 5, 25].max
    address_text = "#{@process_coverage.group_remit.cooperative.street}"
    address_height = height_of_text_box(address_text, left_width - 80, 10)
    
    text_box "Address:", at: [0, address_y], width: 80, size: 10
    text_box address_text, at: [80, address_y], width: left_width - 80, size: 10, style: :bold
    
    # Region - Position based on address height
    region_y = address_y - [address_height + 5, 25].max
    region_text = "#{@process_coverage.group_remit.cooperative.geo_region}"
    region_height = height_of_text_box(region_text, left_width - 80, 10)
    
    text_box "Region:", at: [0, region_y], width: 80, size: 10
    text_box region_text, at: [80, region_y], width: left_width - 80, size: 10, style: :bold
    
    # Branch - Use dynamic height calculation
    branch_text = "#{@process_coverage.group_remit&.coop_branch&.name}"
    branch_height = height_of_text_box(branch_text, right_width - 50, 10)
    
    text_box "Branch:", at: [or_x, start_y2], width: 50, size: 10
    text_box branch_text, at: [or_x + 50, start_y2], width: right_width - 50, size: 10, style: :bold
    
    # Agent - Position based on branch height
    agent_y = start_y2 - [branch_height + 5, 25].max
    agent_text = "#{@process_coverage.group_remit.agreement.agent}"
    agent_height = height_of_text_box(agent_text, right_width - 50, 10)
    
    text_box "Agent:", at: [or_x, agent_y], width: 50, size: 10
    text_box agent_text, at: [or_x + 50, agent_y], width: right_width - 50, size: 10, style: :bold
    
    # Third row: Insurance Plan - Position based on the lowest point of left or right column
    lowest_left = region_y - [region_height + 5, 25].max
    lowest_right = agent_y - [agent_height + 5, 25].max
    start_y3 = [lowest_left, lowest_right].min - 20
    
    text_box "Insurance Plan:", at: [0, start_y3], width: 100, size: 10
    plan_text = "#{@process_coverage.group_remit.agreement.plan} (#{@process_coverage.group_remit.agreement.plan.acronym})"
    plan_height = height_of_text_box(plan_text, @w - 100, 10)
    
    text_box plan_text, at: [100, start_y3], width: @w - 100, size: 10, style: :bold
    
    # Calculate total height used and add appropriate spacing
    total_height_used = start_y - (start_y3 - [plan_height + 5, 25].max)
    move_down 140
  end

  # Helper method to calculate text box height
  def height_of_text_box(text, width, font_size)
    # Estimate height based on text length and width
    # This is a rough calculation - Prawn doesn't provide exact height calculation for text_box
    chars_per_line = (width / (font_size * 0.6)).to_i
    lines = (text.length.to_f / chars_per_line).ceil
    lines * font_size * 1.2 # 1.2 is line height multiplier
  end

  def count_table_section
    # Add additional spacing before the table to ensure no overlap
    move_down 80
    
    # Table header
    table_data = [
      ["Count", "Amount of Coverage", "Effectivity", "Expiry", "Premium Due"]
    ]
    
    # Get agreement and dates
    agreement = @process_coverage.group_remit.agreement.decorate
    effectivity = agreement.is_lppi? ? @process_coverage.get_lppi_effective : @process_coverage.group_remit.batches.first&.effectivity_date
    expiry = agreement.is_lppi? ? @process_coverage.get_lppi_expiry : @process_coverage.group_remit.batches.first&.expiry_date
    
    # Calculate values
    count = @process_coverage.group_remit.batches.where(insurance_status: :approved).count
    coverage_amount = if agreement.is_lppi?
      @process_coverage.group_remit.batches.where(insurance_status: :approved).sum(:loan_amount)
    else
      @process_coverage.group_remit.batches.includes(agreement_benefit: :product_benefits).sum(:coverage_amount)
    end
    premium_due = @process_coverage.group_remit.total_premium("approved")
    
    # Add data row
    table_data << [
      count.to_s,
      psheet_currency(coverage_amount),
      effectivity.strftime("%m/%d/%Y"),
      expiry.strftime("%m/%d/%Y"),
      psheet_currency(premium_due)
    ]
    
    # Create table
    table(table_data, width: @w) do
      row(0).font_style = :bold
      row(0).align = :center
      row(1).align = :center
      cells.borders = [:top, :bottom, :left, :right]
      cells.padding = [5, 5, 5, 5]
    end
    
    move_down 20
  end

  def denied_and_summary_section
    start_y = cursor
    
    # Left side - Denied table (col-4 equivalent)
    denied_width = @w * 0.33
    summary_width = @w * 0.33
    gap = @w * 0.34
    
    # Denied table
    denied_batches = @process_coverage.group_remit.batches.where(insurance_status: "denied")
    denied_count = denied_batches.count
    denied_premium = denied_batches.sum(:premium)
    denied_coverage = @process_coverage.sum_denied_cov(denied_batches)
    service_fee = @process_coverage.sum_denied_batches_sf
    total_denied_premium = @process_coverage.sum_denied_batches_prem
    
    denied_data = [
      [{content: "DENIED MEMBER/S", colspan: 3, align: :center, font_style: :bold}],
      ["Coverage Count", "Premium", "Coverage"],
      [denied_count.to_s, psheet_currency(denied_premium), psheet_currency(denied_coverage)],
      [{content: "Service Fee: #{psheet_currency(service_fee)}", colspan: 3, align: :right}],
      [{content: "Total Denied Premium: #{psheet_currency(total_denied_premium)}", colspan: 3, align: :right}]
    ]
    
    table(denied_data, position: 0, width: denied_width) do
      row(0).font_style = :bold
      row(1).font_style = :bold
      row(1).align = :center
      row(2).align = :center
      cells.borders = [:top, :bottom, :left, :right]
      cells.padding = [3, 3, 3, 3]
    end
    
    # Right side - Summary (col-4 equivalent)
    summary_x = denied_width + gap
    
    premium_due = @process_coverage.group_remit.total_premium("approved")
    unused_premium = @process_coverage.group_remit.type == "LoanInsurance::GroupRemit" ? @process_coverage.group_remit.get_unused_premiums : 0
    service_fee = @process_coverage.group_remit.total_coop_comm("psheet")
    net_premium = @process_coverage.group_remit.total_net_premium("psheet")
    
    # Summary layout matching ERB structure
    text_box "Premium Due", at: [summary_x, start_y], width: summary_width * 0.6, size: 10
    text_box psheet_currency(premium_due), at: [summary_x + summary_width * 0.6, start_y], width: summary_width * 0.4, size: 10, align: :right
    
    text_box "Unuse Premium", at: [summary_x, start_y - 15], width: summary_width * 0.6, size: 10
    text_box psheet_currency(unused_premium), at: [summary_x + summary_width * 0.6, start_y - 15], width: summary_width * 0.4, size: 10, align: :right
    
    text_box "Less Service Fee (#{@process_coverage.group_remit.agreement.coop_sf})", at: [summary_x, start_y - 30], width: summary_width * 0.6, size: 10
    text_box psheet_currency(service_fee), at: [summary_x + summary_width * 0.6, start_y - 30], width: summary_width * 0.4, size: 10, align: :right
    
    # Net Premium (bold italic)
    text_box "Net Premium", at: [summary_x, start_y - 45], width: summary_width * 0.6, size: 10, style: :bold_italic
    text_box psheet_currency(net_premium), at: [summary_x + summary_width * 0.6, start_y - 45], width: summary_width * 0.4, size: 10, align: :right, style: :bold_italic
    
    move_down 70
  end

  def remarks_section
    # Remarks box with card-like structure
    text "Remarks", style: :bold, size: 10
    move_down 5
    
    # Calculate the actual height needed for all remarks
    if @process_coverage.process_remarks.any?
      # Estimate height: each remark needs about 12-15 points, plus padding
      estimated_height = @process_coverage.process_remarks.length * 15 + 20
      # Set a reasonable maximum height to prevent excessive space
      max_height = 300
      remarks_height = [estimated_height, max_height].min
    else
      remarks_height = 60  # Default height for "No remarks"
    end
    
    # Create a bordered box for remarks with calculated height
    bounding_box([0, cursor], width: @w, height: remarks_height) do
      stroke_bounds
      
      # Use padding inside the box
      bounding_box([10, bounds.top - 10], width: bounds.width - 20, height: bounds.height - 20) do
        if @process_coverage.process_remarks.any?
          @process_coverage.process_remarks.each_with_index do |pr, index|
            # Check if we have enough space for this remark
            if cursor > bounds.bottom + 15
              text "#{index + 1}. #{pr.remark} - #{pr.user}", size: 9
              move_down 3
            else
              # If we're running out of space, show a summary
              remaining = @process_coverage.process_remarks.length - index
              text "... and #{remaining} more remarks", size: 9, style: :italic
              break
            end
          end
        else
          text "No remarks", size: 9, style: :italic
        end
      end
    end
    
    move_down 30
  end

  def signatories_section
    # Determine which signatories to show based on approval logic
    if @process_coverage.group_remit.total_premium <= @process_coverage.processor&.und_auth_amount.to_f && @process_coverage.processor == @process_coverage.who_approved
      processor_approved_signature
    elsif @process_coverage.group_remit.total_premium <= @process_coverage.who_approved&.und_auth_amount.to_f
      head_approved_signature
    else
      coso_approved_signature
    end
  end

  def processor_approved_signature
    bounding_box([0, cursor], width: @w/2, height: 80) do
      text "Processed by:", size: 10
      move_down 10
      text "#{@process_coverage&.processor&.signed_fullname}", size: 10, style: :bold
      move_down 5
      text "#{@process_coverage&.processor&.designation}", size: 9
    end
  end

  def head_approved_signature
    # Processed by
    bounding_box([0, cursor], width: @w/2, height: 80) do
      text "Processed by:", size: 10
      move_down 10
      text "#{@process_coverage&.processor&.signed_fullname}", size: 10, style: :bold
      move_down 5
      text "#{@process_coverage&.processor&.designation}", size: 9
    end
    
    # Approved by
    bounding_box([@w/2, cursor + 80], width: @w/2, height: 80) do
      text "Approved by:", size: 10
      move_down 10
      if @process_coverage.who_approved.present?
        text "#{@process_coverage&.who_approved&.signed_fullname}", size: 10, style: :bold
        move_down 5
        text "#{@process_coverage&.who_approved&.designation}", size: 9
      else
        text "#{@process_coverage.branch&.get_head_underwriter&.signed_fullname}", size: 10, style: :bold
        move_down 5
        text "#{@process_coverage.branch&.get_head_underwriter&.designation}", size: 9
      end
    end
  end

  def coso_approved_signature
    # Processed by
    bounding_box([0, cursor], width: @w/3, height: 80) do
      text "Processed by:", size: 10
      move_down 10
      text "#{@process_coverage&.processor&.signed_fullname}", size: 10, style: :bold
      move_down 5
      text "#{@process_coverage&.processor&.designation}", size: 9
    end
    
    # Head Approved by
    bounding_box([@w/3, cursor + 80], width: @w/3, height: 80) do
      text "Approved by:", size: 10
      move_down 10
      text "#{@process_coverage.branch&.get_head_underwriter&.signed_fullname}", size: 10, style: :bold
      move_down 5
      text "#{@process_coverage.branch&.get_head_underwriter&.designation}", size: 9
    end
    
    # COSO Approved by
    bounding_box([@w*2/3, cursor + 80], width: @w/3, height: 80) do
      text "Approved by:", size: 10
      move_down 10
      text "#{@process_coverage.branch&.territory&.coso}", size: 10, style: :bold
      move_down 5
      text "#{@process_coverage.branch&.territory&.coso.designation.titleize}", size: 9
    end
  end

  private

  # No need for these methods as they're available through the included helpers
  # def psheet_currency(amount)
  #   number_with_delimiter(number_with_precision(amount, precision: 2), delimiter: ",")
  # end

  # def month_day_year(date)
  #   date&.strftime("%m/%d/%Y")
  # end
end

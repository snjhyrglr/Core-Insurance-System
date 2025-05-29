class ClaimsPdf < Prawn::Document
  include ApplicationHelper
  def initialize(process_claim, view)
    super(
      top_margin: 70,
      # page_size: 'A4',
      page_size: [612, 1008],
      page_layout: :portrait
    )
    @view = view
    @pc = process_claim
    text 'CLAIMS PROCESSING SHEET', size: 10, style: :bold, align: :center

    text "#{@pc.claim_type.name.titleize}", size: 9, align: :center
    text "CLAIM ID# #{@pc.id}", size: 9, align: :center
    move_down 10
    cur = cursor

    insured_information
    # claim_details
    # benefit_distribution(cur)
    insurance_details(cur)
    move_down 10
    claim_coverage
    move_down 10
    cur2 = cursor
    claim_approver(cur2)
    benefit_distribution(cur2)
    claim_remarks(cur)
    cur = cursor
    cursor = cur
    # processing_steps(cur2)
  end

  def num_format(num)
    @view.number_to_currency(num, :unit => '')
  end

  def insured_information
    bounding_box([0, cursor], width: 300, height: 320) do
      # transparent(0.5) { stroke_bounds }
      gap = 20
      y_position = cursor
      text 'I. Insured Information', size: 10, style: :bold
      move_down 10
      indent(10) do
        bounding_box([0, y_position - gap], width: 200, height: 20) do
          text 'Insured:', size: 9
        end
        bounding_box([100, y_position - gap], width: 190, height: 30) do
          text @pc.insurable.get_fullname, size: 9, style: :bold
          text "Birthdate: #{to_shortdate(@pc.insurable.birthdate)} Age: #{@pc.age}", size: 9
          # transparent(0.5) { stroke_bounds }
        end
        # y_position -= 20
        move_down 10
        y_position = cursor
        bounding_box([0, y_position], width: 200, height: 20) do
          text 'Cooperative:', size: 9
        end
        bounding_box([100, y_position], width: 190, height: 70) do
          text @pc.cooperative.name, size: 8, style: :bold
          text @pc.cooperative.get_address, size: 8
          # text @pc.cooperative.geo_region.name, size: 9
          # transparent(0.5) { stroke_bounds }
        end
      end
      move_down 10
      claim_details
    end

  end

  def claim_details
    # bounding_box([0, cursor], width: 300, height: 230) do
    # transparent(0.5) { stroke_bounds 
    text 'II. Claim Details', size: 10, style: :bold
    move_down 10
    indent(10) do
      # y_position = cursor
      # y_position = bounds.top
      # gap = 15
      # y_position -= gap
      claim_detail_show(cursor, 'Date Filed:', to_shortdate(@pc.date_file))
      move_down 5
      claim_detail_show(cursor, 'Date Incident:', to_shortdate(@pc.date_incident))
      move_down 5
      claim_detail_show(cursor, 'Nature of Claim:', @pc.claim_type_nature.name)
      move_down 5
      claim_detail_show(cursor, 'Cause:', @pc.cause.name)

      unless @pc.claim_cause.nil?
        unless @pc.claim_cause.icd.empty?
          move_down 5
          claim_detail_show(cursor, 'ICD:', @pc.claim_cause.icd)
        end
        unless @pc.claim_cause.acd.nil? or @pc.claim_cause.acd.empty?
          move_down 5
          claim_detail_show(cursor, 'ACD:', @pc.claim_cause.acd)
        end
        unless @pc.claim_cause.ucd.nil? or @pc.claim_cause.ucd.empty?
          move_down 5
          claim_detail_show(cursor, 'UCD:', @pc.claim_cause.ucd)
        end
        unless @pc.claim_cause.osccd.nil? or @pc.claim_cause.osccd.empty?
          move_down 5
          claim_detail_show(cursor, 'OSCCD:', @pc.claim_cause.osccd)
        end

        unless @pc.claim_cause.postmortem.nil? or @pc.claim_cause.postmortem.empty?
          move_down 5
          claim_detail_show(cursor, 'Postmortem:', @pc.claim_cause.postmortem)
        end
        # unless @pc.claim_cause.cause_of_incident.nil? or @pc.claim_cause.cause_of_incident.empty?
        unless @pc.claim_cause.cause_of_incident.empty?
          move_down 5
          claim_detail_show(cursor, 'Cause of Incident:', @pc.claim_cause.cause_of_incident)
        end

      end
    end
    # end
  end

  def insurance_details(cur)
    y_position = cur
    bounding_box([310, y_position], width: 220, height: 300) do
      # transparent(0.5) { stroke_bounds }
      text 'III. Insurance Details', size: 10, style: :bold

      indent(10) do
        y_position = bounds.top
        gap = 20
        y_position -= gap
        bounding_box([0, y_position], width: 100, height: 10) do
          text 'Plan:', size: 9
        end
        bounding_box([50, y_position], width: 180) do
          text @pc.agreement.plan.name, size: 9
        end
        if @pc.agreement_benefit.present?
          move_down 10
          bounding_box([50, cursor], width: 180) do
            text @pc.agreement_benefit.name, size: 8
          end
        end
        if @pc.agreement.moa_name.present? 
          move_down 10
          bounding_box([50, cursor], width: 180) do
            text @pc.agreement.moa_name, size: 8
          end
        end
        data = [['Benefit(s)', 'Amount']]
        @pc.claim_benefits.each do |cb|
          data += [["#{cb.benefit.name}","#{num_format(cb.amount)}"]]
        end
        data += [['Total',"#{num_format(@pc.claim_benefits.sum(:amount))}"]]
        table data do
          row(0).font_style = :bold
          columns(1).align = :right
          self.column_widths = [130,80]
          self.cell_style = {:size => 8}
        end
      end
      move_down 10
      claim_confinement if @pc.claim_confinements.present?
    end
  end

  def processing_steps(cur)
    y_position = cur - 20
    bounding_box([310, y_position], width: 220) do
      # transparent(0.5) { stroke_bounds }
      y_position = y_position
      gap = 20
      text 'VII. Processing Steps', size: 10, style: :bold
      move_down 10
      y_position -= gap
      indent(10) do
        y_position = bounds.top
        data = [['Process', 'Date']]
        subquery = ProcessTrack.select('route_id, MAX(created_at) as latest_created_at').group(:route_id)
        pt = @pc.process_tracks.joins("INNER JOIN (#{subquery.to_sql}) AS sub ON process_tracks.route_id = sub.route_id AND process_tracks.created_at = sub.latest_created_at").order('sub.latest_created_at')
        # raise "errors"
        pt.each do |ct|
          # @pc.process_tracks.order(created_at: :desc).each do |ct|
          data += [[ "#{Claims::ProcessClaim.get_route(ct.route_id).to_s.humanize.titleize}
                 by #{ct.user}", "#{to_shortdate(ct.created_at)}" ]]
          y_position -= gap
        end
        table data do
          row(0).font_style = :bold
          columns(1).align = :center
          self.column_widths = [130,80]
          self.cell_style = {:size => 8}
        end
      end
    end
  end

  def claim_coverage
    # bounding_box([0, cursor], width: 530) do
    # transparent(0.5) { stroke_bounds }
    text 'IV. Policy Coverage', size: 10, style: :bold
    indent(10) do
      data = [['#','ORNO', 'ORdate', 'Effectivity','Expiry','Insured','Benefit','Status','Duration', 'Code']]
      data += [[ {content: 'Current', colspan: 10} ]]
      i = 1
      @pc.claim_coverages.where(coverage_type: 'Current').each do |cc|
        data += [["#{i}","#{cc.orno}","#{to_shortdate(cc.or_date)}","#{to_shortdate(cc.effectivity)}","#{to_shortdate(cc.expiry)}","#{num_format(cc.amount)}","#{num_format(cc.amount_cover)}",
"#{cc.status}","#{cc.get_duration}", "#{cc.ifrs_code}"]]
        i += 1
      end
      data += [[ {content: 'Total', colspan: 5}, "#{num_format(@pc.claim_coverages.where(coverage_type: "Current").sum(:amount))}",
"#{num_format(@pc.claim_coverages.where(coverage_type: "Current").sum(:amount_cover))}", {content: '', colspan: 3} ]]
      previous = @pc.claim_coverages.where(coverage_type: 'Previous')
      unless previous.empty?
        data += [[ {content: 'Previous', colspan: 10} ]]
        previous.each do |cc|
          data += [["#{i}","#{cc.orno}","#{to_shortdate(cc.or_date)}","#{to_shortdate(cc.effectivity)}","#{to_shortdate(cc.expiry)}","#{num_format(cc.amount)}","#{num_format(cc.amount_cover)}",'',
'','']]
          i += 1
        end
      end
      table data do
        row(0).font_style = :bold
        # columns(0).align = :center
        columns(4..6).align = :right
        # self.column_widths = [40,60,60,60,60,60,40,110]
        # self.column_widths = bounds.width / data.first.size
        self.cell_style = {:size => 8}
      end
    end
    # end
  end

  def claim_remarks(cur)
    # cursor = cur
    
    move_down 10
    text 'VI. Recommendations', size: 10, style: :bold
    indent(10) do
      @pc.claim_remarks.where(coop: 0).order(created_at: :desc).each do |cr|
        status = ''
        status += "(#{cr.status.titleize})" unless cr.status.nil?

        if cursor < 50  # Adjust this threshold as needed
          start_new_page
        end
        bounding_box([10, cursor], width: 280) do
          text "<b>#{cr.user.userable.get_fullname} </b><b>" + status + '</b>' + "<i> #{cr.created_at} </i>" , size: 8, inline_format: true
          text cr.remark, size: 8, align: :justify
          move_down 10
        end
      end
      # table data do
      #   row(0).font_style = :bold
      #   # columns(4..6).align = :right
      #   self.column_widths = [120,50,300]
      #   self.cell_style = {:size => 8}
      # end
    end
  end

  def benefit_distribution(cur)
    bounding_box([0, cur], width: 300) do 
      text 'V. Benefit Distribution', size: 10, style: :bold
      move_down 10
      data = [['Particulars', 'Amount']]
      @pc.claim_distributions.each do |cd|
        data += [["#{cd.name} (#{cd.relationship})","#{num_format(cd.amount)}"]]
      end
      data += [['Total',"#{num_format(@pc.claim_distributions.sum(:amount))}"]]
      indent(10) do
        table data do
          row(0).font_style = :bold
          columns(1).align = :right
          self.column_widths = [200,60]
          self.cell_style = {:size => 8}
        end
      end
    end
  end

  def claim_approver(cur)
    bounding_box([310, cur], width: 220) do
      text 'VII. Claims Approver', size: 10, style: :bold
      data = [[ 'Approver', 'Signature' ]]
      @pc.claim_approvers.order(:approver_type).each do |ca|
        data += [[ "#{ca.user}
                #{ca.user.userable.designation}",'' ]]
      end
      indent(10) do
        table data do
          self.column_widths = [130,80]
          self.cell_style = {:size => 9}
        end
      end
      coop_bank if @pc.cooperative.coop_banks.present?
    end
  end

  def claim_confinement
    text 'Confinement', size: 10, style: :bold
    move_down 10
    data = [['Date Confinement', 'Days', 'Amount']]
    @pc.claim_confinements.each do |cc|
      data += [["#{to_shortdate(cc.date_admit)} to #{to_shortdate(cc.date_discharge)}","#{cc.terms}","#{num_format(cc.amount)}"]]
    end
    indent(10) do
      table data do
        row(0).font_style = :bold
        columns(2).align = :right
        self.column_widths = [125,30,50]
        self.cell_style = {:size => 8}
      end
    end
  end

  def coop_bank
    move_down 10
    # text 'Bank Details', size: 10, style: :bold
    data = [['Bank']]
    @pc.cooperative.coop_banks.each do |cb|
      # @pc.claim_confinements.each do |cc|
      data += [["#{cb.name}
                #{cb.bank} - #{cb.branch}
                #{cb.account_number}"]]
    end
    indent(10) do
      table data do
        row(0).font_style = :bold
        # columns(2).align = :right
        # self.column_widths = [100]
        self.cell_style = {:size => 8}
      end
    end
  end

  def claim_detail_show(y_position ,title , value)
    bounding_box([0, y_position], width: 100, height: 10) do
      text title, size: 9
    end
    bounding_box([100, y_position], width: 350) do
      text value, size: 8
    end
  end


end

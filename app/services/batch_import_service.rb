class BatchImportService
  include SpreadsheetReader

  attr_reader :spreadsheet, :group_remit, :cooperative, :agreement, :current_user, :progress_tracker
  def initialize(spreadsheet, group_remit, cooperative, current_user)
    @spreadsheet = spreadsheet
    @group_remit = group_remit
    @cooperative = cooperative
    @agreement = @group_remit.agreement
    @current_user = current_user

    @gyrt_plans = ['GYRT', 'GYRTF']
    @gyrt_ranking_plans = ['GYRTBR', 'GYRTFR']
    @gyrt_family_plans = ['GYRTF', 'GYRTFR', 'KOOPamilya']

    @principal_headers = [
      'No.', 'Certificate No.', 'Last Name', 'First Name', 'Middle Name', 'Suffix', 'Marital Status', 'Birthdate',
      'Gender', 'Age', 'Effectivity Date', 'Expiry Date', 'Terms', 'Benefit Type', 'Premium'
    ]
    @dependent_headers = [
      'No.', 'Certificate No.', 'Principal Last Name', 'Principal First Name', 'Principal Birthdate',
      'Dependent Last Name', 'Dependent First Name', 'Dependent Middle Name', 'Dependent Suffix', 'Dependent Birthdate',
      'Age', 'Effectivity Date', 'Expiry Date', 'Terms', 'Relationship', 'Premium'
    ]

    @progress_tracker = @group_remit.create_progress_tracker(progress: 0.0)
  end

  def import
    initialize_counters_and_arrays
    # Principal batch import section
    # principal_headers = extract_headers(@spreadsheet, 'PRINCIPAL', 1)

    # if principal_headers.nil?
    #   return 'Incorrect/Missing sheet name: PRINCIPAL'
    # end

    principal_spreadsheet = parse_file('Principals List', @principal_headers)
    # binding.pry
    if principal_spreadsheet.nil?
      return 'Incorrect template or missing sheet name: Listing'
    end
    # missing_principal_headers = check_missing_headers('PRINCIPAL', @principal_headers, principal_headers)

    # return missing_principal_headers if missing_principal_headers

    # Dependent batch import section
    # dependent_headers = extract_headers(@spreadsheet, 'DEPENDENT')

    # if dependent_headers.nil?
    #   return 'Incorrect/Missing sheet name: DEPENDENT'
    # end

    dependent_spreadsheet = parse_file('Dependents List', @dependent_headers)
    # missing_dependent_headers = check_missing_headers('DEPENDENT', @dependent_headers, dependent_headers)
    # return missing_dependent_headers if missing_dependent_headers
    covered_members = @agreement.group_remits.joins(:batches)
    available_member_list = @cooperative.unselected_coop_members(covered_members.pluck(:coop_member_id))

    # total_members = principal_spreadsheet.drop(1).count + dependent_spreadsheet.drop(1).count
    total_members = principal_spreadsheet.drop(1).count

    progress_counter = 0

    principal_spreadsheet.drop(1).each do |row|
      batch_hash = extract_batch_data(row)
      member = find_or_initialize_member(batch_hash)
      coop_member = @cooperative.coop_members.find_by(member_id: member.id)

      next if member.first_name.blank? && member.last_name.blank?

      unless member.persisted?
        create_denied_member(member, 'Unenrolled member.')
        progress_counter += 1
        update_progress(total_members, progress_counter)
        next
      end

      unless @current_user.is_mis?
        # checks if member is already in another group remit/batch remit
        without_coverage_member = available_member_list.find_by(id: coop_member.id)

        if without_coverage_member.nil?
          previous_group_remit = @agreement.group_remits.joins(batches: :coop_member).where(coop_members: {id: coop_member.id}).order(effectivity_date: :desc).first
          create_denied_member(member, "Member already exist in other batch or list: #{previous_group_remit.name}")
          progress_counter += 1
          update_progress(total_members, progress_counter)
          next
        end

        if @gyrt_ranking_plans.include?(@agreement.plan.acronym)
          unless row['Benefit Type'].present?
            progress_counter += 1
            update_progress(total_members, progress_counter)
            create_denied_member(member, 'Missing benefit type')
            next
          end
        end
      end

      # principal_benefit = find_agreement_benefit(benefit_type: batch_hash[:benefit_type])

      # if principal_benefit.nil?
      #   create_denied_member(member, "'#{batch_hash[:benefit_type]}' - option not found in the agreement")
      #   progress_counter += 1
      #   update_progress(total_members, progress_counter)
      #   next
      # end

      duplicate_member = find_duplicate_member(coop_member.id)

      if duplicate_member && @current_user.is_coop_user?
        # add_duplicate_member(member)
        create_denied_member(member, 'Member already exist in the list.')
      else
        begin
          create_batch(member, batch_hash)
        rescue ActiveRecord::RecordNotFound
          create_denied_member(member,
"'#{batch_hash[:benefit_type]}' - option not found in the agreement. Available options are: #{@agreement.agreement_benefits.where(principal_id: nil).map(&:name).join(', ')}")
        end
      end


      progress_counter += 1
      update_progress(total_members, progress_counter)
    end

    if @gyrt_family_plans.include?(@agreement.plan.acronym)

      dependent_spreadsheet.drop(1).each do |row|
        # if [row["Principal Last Name"], row["Principal Middle Name"], row["Principal Middle Name"], row["Principal Birthdate"]].any?(&:nil?)
        #   next
        # end

        member_name = {
          first_name: row['Principal First Name'].to_s.squish.upcase,
          last_name: row['Principal Last Name'].to_s.squish.upcase,
          birth_date: row['Principal Birthdate']
        }

        member = find_or_initialize_member(member_name)

        dependent_hash = {
          first_name: row['Dependent First Name'].to_s.upcase,
          middle_name: row['Dependent Middle Name'].to_s.upcase,
          last_name: row['Dependent Last Name'].to_s.upcase,
          birth_date: row['Dependent Birthdate'],
          relationship: row['Relationship'].to_s.upcase.strip,
          # beneficiary: row['Beneficiary?'],
          # dependent: row['Dependent?'],
          premium: @current_user.is_mis? && row['Premium'].present? && @group_remit.is_old_process? ? row['Premium'].to_f : nil
        }

        next if member.first_name.blank? && member.last_name.blank?

        unless member.persisted?
          create_denied_member(member, "(Rejected dependent: #{dependent_hash[:first_name]} #{dependent_hash[:middle_name]} #{dependent_hash[:last_name]}) - Principal is not a cooperative member.", nil,
  true)
          progress_counter += 1
          update_progress(total_members, progress_counter)
          next
        end

        begin
          relationship = case dependent_hash[:relationship]
                          when 'DAUGHTER', 'SON'
                            'CHILD'
                          when 'FATHER', 'MOTHER'
                            'PARENT'
                          else
                            dependent_hash[:relationship]
                         end

          dependent = member.member_dependents.find_or_create_by(
            first_name: dependent_hash[:first_name],
            middle_name: dependent_hash[:middle_name],
            last_name: dependent_hash[:last_name],
            birth_date: dependent_hash[:birth_date],
            relationship: relationship
          )
          dependent.save!
        rescue ActiveRecord::RecordInvalid => e
          message = e.message.gsub('Validation failed: ', '')
          create_denied_member(member, "(Rejected dependent: #{dependent.to_s}) - #{message}", nil, true)
          progress_counter += 1
          update_progress(total_members, progress_counter)
          next
        end

        unless member.persisted?
          create_denied_member(member, "(Rejected dependent: #{dependent.to_s}) - Principal not enrolled in the plan.", nil, true)
          progress_counter += 1
          update_progress(total_members, progress_counter)
          next
        end

        coop_member = @cooperative.coop_members.find_by(member_id: member.id)
        batch = @group_remit.batches.find_by(coop_member_id: coop_member.id)

        if member.nil? || batch.nil?
          create_denied_member(member, "(Rejected dependent: #{dependent.to_s}) - Principal not enrolled in the plan.", nil, true)
          progress_counter += 1
          update_progress(total_members, progress_counter)
          next
        end

        if @agreement.plan.dependable? && batch.agreement_benefit.with_dependent?
          batch_dependent = batch.batch_dependents.find_or_initialize_by(
            member_dependent_id: dependent.id,
          )
          # insured_type = batch_dependent.insured_type(dependent.relationship)
          # dependent_agreement_benefits = agreement_benefits.where("name LIKE ?", "%#{batch.agreement_benefit.name}%").find_by(insured_type: insured_type)
          # unless dependent_agreement_benefits.present?
          #   dependent_agreement_benefits = agreement_benefits.find_by(insured_type: insured_type)
          # end

          dependent_benefit = find_agreement_benefit(dependent_id: dependent.id)

          if dependent_benefit.nil?
            create_denied_member(member, "(Rejected dependent: #{dependent.to_s}) - benefit for '#{dependent_hash[:relationship]}' relationship not found in the agreement", nil, true)
            progress_counter += 1
            update_progress(total_members, progress_counter)
            next
          end

          batch_dependent.set_premium_and_service_fees(dependent_benefit, @group_remit, @current_user.is_mis? && @group_remit.is_old_process? ? dependent_hash[:premium] : nil)

          if batch_dependent.save!
            increment_dependents_counter
          end

          if dependent.age < batch_dependent.agreement_benefit.min_age or dependent.age > batch_dependent.agreement_benefit.max_age

            batch_dependent.insurance_status = :denied

            if dependent.age > batch_dependent.agreement_benefit.max_age
              batch_dependent.batch_remarks.build(remark: 'Dependent age is over the maximum age limit of the plan.', status: :denied, user_type: @current_user.userable_type,
  user_id: @current_user.userable.id)
            else
              batch_dependent.batch_remarks.build(remark: 'Dependent age is below the minimum age limit of the plan.', status: :denied, user_type: @current_user.userable_type,
  user_id: @current_user.userable.id)
            end

            batch_dependent.save!
          end
        end

        # if dependent_hash[:beneficiary].to_s.strip.upcase == 'TRUE'
        #   batch_beneficiary = batch.batch_beneficiaries.find_or_create_by(member_dependent_id: dependent.id)
        # end

        progress_counter += 1
        update_progress(total_members, progress_counter)

      end
    end

    # return the result of the import
    {
      added_members_counter: @added_members_counter,
      denied_members_counter: @denied_members_counter,
      added_dependents_counter: @added_dependents_counter,
      denied_dependents_counter: @denied_dependents_counter
    }
  end

  private

  def parse_file(sheet_name, headers)
    begin
      rows = @spreadsheet.sheet(sheet_name).parse

      file = rows[16..-1].map do |row|
        headers.zip(row).to_h
      end.delete_if { |row| row.values.all?(&:blank?) }
    rescue RangeError
      return nil
    end

    file
  end

  def create_denied_member(member, reason, effectivity = nil, dependent = nil)
    age = member.instance_of?(MemberDependent)  ? member.age : member.age(effectivity)

    denied_member = DeniedMember.create!(
      last_name: member.last_name,
      first_name: member.first_name,
      middle_name: member.middle_name,
      age: member.birth_date.nil? ? 0 : age,
      group_remit: @group_remit
    )
    denied_member.reason = reason
    denied_member.save!

    if dependent
      increment_denied_dependents_counter
    else
      increment_denied_members_counter
    end
  end

  def find_agreement_benefit(dependent_id: nil, benefit_type: nil)
    agreement_benefits = @agreement.agreement_benefits

    if benefit_type.present?
      agreement_benefit = agreement_benefits.find_by(name: benefit_type)
      return nil if agreement_benefit.nil?
    elsif dependent_id.present?
      dependent = MemberDependent.find(dependent_id)
      principal = dependent.member
      coop_member = @cooperative.coop_members.find_by(member_id: principal.id)
      principal_benefit = @group_remit.batches.find_by(coop_member_id: coop_member.id).agreement_benefit
      agreement_benefit = principal_benefit.dependents.find_by(relationship_id: dependent.relationship_id)

      return nil if agreement_benefit.nil?
    else
      agreement_benefit = agreement_benefits.find_by(principal_id: nil)
      return nil if agreement_benefit.nil?
    end

    agreement_benefit
  end

  def initialize_counters_and_arrays
    @added_members_counter = 0
    @added_dependents_counter = 0
    @denied_members_counter = 0
    @denied_dependents_counter = 0
  end

  def extract_batch_data(row)
    {
      certificate_no: capitalize_then_squish(row['Certificate No.']),
      last_name: capitalize_then_squish(row['Last Name']),
      first_name: capitalize_then_squish(row['First Name']),
      middle_name: capitalize_then_squish(row['Middle Name']),
      marital_status: capitalize_then_squish(row['Marital Status']),
      suffix: capitalize_then_squish(row['Suffix']),
      birth_date: row['Birthdate'],
      gender: capitalize_then_squish(row['Gender']),
      effectivity_date: row['Effectivity Date'],
      expiry_date_date: row['Expiry Date'],
      benefit_type: capitalize_then_squish(row['Benefit Type']),
      premium: @current_user.is_mis? && row['Premium'].present? && @group_remit.is_old_process? ? row['Premium'].to_f : nil
    }
  end

  def capitalize_then_squish(value)
    value.to_s.squish.upcase
  end

  def find_or_initialize_member(batch_hash)
    @cooperative.members.find_or_initialize_by(
      first_name: batch_hash[:first_name],
      last_name: batch_hash[:last_name],
      # middle_name: batch_hash[:middle_name],
      birth_date: batch_hash[:birth_date]
    )
  end

  # def age_not_within_range?(member, age_min_max, effectivity_date)
  #     member.age(effectivity_date) < age_min_max[:min_age] || member.age(effectivity_date) > age_min_max[:max_age]
  # end

  def increment_denied_members_counter
    @denied_members_counter += 1
  end

  def increment_denied_dependents_counter
    @denied_dependents_counter += 1
  end

  def increment_dependents_counter
    @added_dependents_counter += 1
  end

  def find_duplicate_member(id)
    @group_remit.batches.find_by(coop_member_id: id)
  end

  def create_batch(member, batch_hash)
    effectivity_date = batch_hash[:effectivity_date].is_a?(Date) ? batch_hash[:effectivity_date] : Date.strptime(batch_hash[:effectivity_date], '%m/%d/%Y')

    coop_member = member.coop_members.find_by(cooperative: @cooperative)
    new_batch = Batch.new(coop_member_id: coop_member.id, effectivity_date: effectivity_date, expiry_date: batch_hash[:expiry_date_date], reference_no: batch_hash[:certificate_no])
    new_batch.creator_id = @current_user.id
    new_batch.creator_type = @current_user.userable.class.name
    b_rank = @group_remit.agreement.agreement_benefits.find_by(name: batch_hash[:benefit_type])

    Batch.process_batch(
      new_batch,
      @group_remit,
      b_rank,
      @current_user.is_mis? && (batch_hash[:premium].present? && batch_hash[:premium] > 0) && @group_remit.is_old_process? ? batch_hash[:premium] : nil
    )


    if new_batch.recent? #FOR NEW
      if member.age(new_batch.effectivity_date) < new_batch.agreement_benefit.min_age or member.age(new_batch.effectivity_date) > new_batch.agreement_benefit.max_age

        new_batch.insurance_status = :denied

        if member.age(new_batch.effectivity_date) > new_batch.agreement_benefit.max_age && new_batch.new_record?
          new_batch.batch_remarks.build(remark: 'Member age is over the maximum age limit of the plan.', status: :denied, user_type: @current_user.userable_type, user_id: @current_user.userable_id)
        else
          new_batch.batch_remarks.build(remark: 'Member age is below the minimum age limit of the plan.', status: :denied, user_type: @current_user.userable_type, user_id: @current_user.userable_id)
        end

      end
    else
      #FOR RENEWAL
      if member.age(new_batch.effectivity_date) > new_batch.agreement_benefit.exit_age
        new_batch.batch_remarks.build(remark: 'Member age is over the maximum age limit of the plan.', status: :denied, user_type: @current_user.userable_type, user_id: @current_user.userable_id)
      end
    end

    @group_remit.batches << new_batch

    new_batch.save!

    new_batch.denied? ? @denied_members_counter += 1 : @added_members_counter += 1
  end
end

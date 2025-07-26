require 'rails_helper'

RSpec.describe Batch, type: :model do
  let(:coop_member) { create(:coop_member) }
  let(:member) { create(:member) }
  let(:agreement_benefit) { create(:agreement_benefit) }
  let(:invoice) { create(:treasury_cashier_entry) }
  let(:creator) { create(:employee) }
  let(:editor) { create(:employee) }

  let(:batch) do
    create(:batch,
      coop_member: coop_member,
      member: member,
      agreement_benefit: agreement_benefit,
      invoice: invoice,
      creator: creator,
      editor: editor,
      status: :recent,
      insurance_status: :pending,
      payment_category: :regular
    )
  end

  describe 'associations' do
    it { should belong_to(:coop_member) }
    it { should belong_to(:member).optional }
    it { should belong_to(:agreement_benefit).optional }
    it { should belong_to(:invoice).optional }
    it { should belong_to(:creator).optional }
    it { should belong_to(:editor).optional }

    it { should have_one(:cooperative).through(:coop_member) }
    it { should have_many(:claim_coverages) }
    it { should have_many(:batch_group_remits) }
    it { should have_many(:group_remits).through(:batch_group_remits) }
    it { should have_many(:batch_health_decs).dependent(:destroy) }
    it { should have_many(:batch_dependents).dependent(:destroy) }
    it { should have_many(:member_dependents).through(:batch_dependents) }
    it { should have_many(:batch_beneficiaries).dependent(:destroy) }
    it { should have_many(:member_dependents).through(:batch_beneficiaries) }
    it { should have_many(:batch_remarks).dependent(:destroy) }
    it { should have_many(:reserve_batches).dependent(:destroy) }
    it { should have_many(:adjusted_coverages).dependent(:destroy) }
    it { should have_many(:notifications) }
    it { should have_many(:coverage_notifications).dependent(:destroy) }
  end

  describe 'enums' do
    it { should define_enum_for(:status).with_values(
      recent: 0,
      renewal: 1,
      transferred: 2,
      reinstated: 3,
      for_reconsideration: 4,
      reloan: 5,
      terminated: 6,
      expired: 7,
      migrated: 8
    ) }

    it { should define_enum_for(:insurance_status).with_values(
      approved: 0,
      denied: 1,
      pending: 2,
      for_review: 3,
      md_recom: 4,
      encoded: 5,
      with_discrepancy: 6,
      reconsidered: 7
    ) }

    it { should define_enum_for(:payment_category).with_values(
      regular: 0,
      under_payment: 1,
      over_payment: 2
    ) }
  end

  describe 'scopes' do
    let!(:batch_with_member_name) { create(:batch, member: create(:member, first_name: 'John', last_name: 'Doe')) }
    let!(:batch_with_different_name) { create(:batch, member: create(:member, first_name: 'Jane', last_name: 'Smith')) }
    let!(:coop_member_batch) { create(:batch, member: create(:member, coop_member: true)) }
    let!(:regular_member_batch) { create(:batch, member: create(:member, coop_member: false)) }
    let!(:paid_batch) { create(:batch, insurance_status: :approved) }
    let!(:unpaid_batch) { create(:batch, insurance_status: :pending) }

    describe '.filter_by_member_name' do
      it 'filters batches by member name' do
        expect(Batch.filter_by_member_name('John')).to include(batch_with_member_name)
        expect(Batch.filter_by_member_name('John')).not_to include(batch_with_different_name)
      end
    end

    describe '.coop_member' do
      it 'returns only coop member batches' do
        expect(Batch.coop_member).to include(coop_member_batch)
        expect(Batch.coop_member).not_to include(regular_member_batch)
      end
    end

    describe '.paid_coverages' do
      before do
        paid_batch.update!(invoice: create(:treasury_cashier_entry))
        paid_batch.invoice.payment_receipts.create!(status: :posted)
      end

      it 'returns approved batches with posted payment receipts' do
        expect(Batch.paid_coverages).to include(paid_batch)
        expect(Batch.paid_coverages).not_to include(unpaid_batch)
      end
    end
  end

  describe 'class methods' do
    describe '.get_member_gyrt_coverages' do
      let(:member) { create(:member) }
      let!(:batch) { create(:batch, member: member) }

      it 'returns batches for specific member' do
        expect(Batch.get_member_gyrt_coverages(member)).to include(batch)
      end
    end

    describe '.get_reserves' do
      let(:date) { Date.new(2024, 6, 15) }
      let!(:batch1) { create(:batch, expiry_date: Date.new(2024, 12, 31), insurance_status: :approved) }
      let!(:batch2) { create(:batch, expiry_date: Date.new(2024, 5, 31), insurance_status: :approved) }

      it 'returns approved batches with expiry date on or after given date' do
        expect(Batch.get_reserves(date)).to include(batch1)
        expect(Batch.get_reserves(date)).not_to include(batch2)
      end
    end

    describe '.get_gyrt_encoded' do
      let(:user_id) { 123 }
      let(:plan) { create(:plan, id: 1) }
      let(:agreement) { create(:agreement, plan: plan) }
      let(:group_remit) { create(:group_remit, agreement: agreement, mis_user: user_id) }
      let!(:batch) { create(:batch, group_remits: [group_remit]) }

      it 'counts encoded batches for specific user' do
        expect(Batch.get_gyrt_encoded(user_id)).to eq(1)
      end
    end

    describe '.compute_terms' do
      let(:effectivity_date) { Date.new(2024, 1, 15) }
      let(:expiry_date) { Date.new(2024, 12, 15) }

      it 'calculates terms correctly' do
        terms = Batch.compute_terms(expiry_date, effectivity_date)
        expect(terms).to eq(11) # 11 months difference
      end
    end

    describe '.process_batch' do
      let(:group_remit) { create(:group_remit) }
      let(:rank) { 1 }
      let(:premium) { 1000 }

      it 'processes batch with given parameters' do
        processed_batch = Batch.process_batch(batch, group_remit, rank, premium)
        expect(processed_batch).to be_a(Batch)
        expect(processed_batch.premium).to eq(premium)
      end
    end

    describe '.check_plan' do
      let(:agreement) { create(:agreement, plan: create(:plan, acronym: 'LPPI')) }
      let(:group_remit) { create(:group_remit, agreement: agreement) }
      let(:rank) { 1 }
      let(:premium) { 1000 }

      it 'checks plan and processes accordingly' do
        result = Batch.check_plan(agreement, batch, rank, group_remit, premium)
        expect(result).to be_present
      end
    end

    describe '.expiry_and_today_month_diff' do
      let(:expiry_date) { Date.new(2024, 12, 15) }

      it 'calculates month difference from today' do
        diff = Batch.expiry_and_today_month_diff(expiry_date)
        expect(diff).to be_a(Integer)
      end
    end

    describe '.get_pending_gyrt' do
      let(:group_remits) { [create(:group_remit)] }
      let!(:batch) { create(:batch, group_remits: group_remits, insurance_status: :pending) }

      it 'returns pending batches for given group remits' do
        expect(Batch.get_pending_gyrt(group_remits)).to include(batch)
      end
    end

    describe '.compute_gross_premium' do
      let!(:batch1) { create(:batch, insurance_status: :approved, premium: 1000) }
      let!(:batch2) { create(:batch, insurance_status: :approved, premium: 2000) }
      let!(:batch3) { create(:batch, insurance_status: :denied, premium: 500) }

      it 'sums premiums of approved and reconsidered batches' do
        expect(Batch.compute_gross_premium).to eq(3000)
      end
    end

    describe '.get_unused_premiums' do
      let(:current_user) { create(:employee) }

      before do
        allow(current_user).to receive(:is_treasurer?).and_return(true)
      end

      it 'returns unused premiums for treasurer' do
        expect(Batch.get_unused_premiums(current_user)).to be_a(ActiveRecord::Relation)
      end
    end

    describe '.compute_coop_commission' do
      it 'computes cooperative commission' do
        expect(Batch.compute_coop_commission).to be_a(Numeric)
      end
    end

    describe '.get_denied_principal_premiums' do
      let!(:batch1) { create(:batch, insurance_status: :denied, premium: 1000) }
      let!(:batch2) { create(:batch, insurance_status: :denied, premium: 2000) }
      let!(:batch3) { create(:batch, insurance_status: :approved, premium: 500) }

      it 'sums premiums of denied batches' do
        expect(Batch.get_denied_principal_premiums).to eq(3000)
      end
    end

    describe '.compute_net_premium' do
      let!(:batch1) { create(:batch, insurance_status: :approved, premium: 1000) }
      let!(:batch2) { create(:batch, insurance_status: :approved, premium: 2000) }
      let!(:batch3) { create(:batch, insurance_status: :denied, premium: 500) }

      it 'computes net premium' do
        expect(Batch.compute_net_premium).to be_a(Numeric)
      end
    end
  end

  describe 'instance methods' do
    describe '#get_batch_main_benefit_coverage' do
      let(:product_benefit) { create(:product_benefit, main: true, coverage_amount: 50000) }

      before do
        agreement_benefit.product_benefits << product_benefit
      end

      it 'returns main benefit coverage amount' do
        expect(batch.get_batch_main_benefit_coverage).to eq(50000)
      end
    end

    describe '#full_name' do
      context 'when first_name and last_name are blank' do
        before do
          batch.first_name = nil
          batch.last_name = nil
        end

        it 'returns member full name' do
          member.first_name = 'John'
          member.last_name = 'Doe'
          expect(batch.full_name).to eq('John Doe')
        end
      end

      context 'when first_name and last_name are present' do
        before do
          batch.first_name = 'Jane'
          batch.last_name = 'Smith'
        end

        it 'returns batch full name' do
          expect(batch.full_name).to eq('Jane Smith')
        end
      end
    end

    describe '#update_valid_health_dec' do
      it 'updates valid_health_dec to true' do
        batch.update_valid_health_dec
        expect(batch.valid_health_dec).to be true
      end
    end

    describe '#member_details' do
      it 'returns the member' do
        expect(batch.member_details).to eq(member)
      end
    end

    describe '#get_benefits' do
      it 'returns agreement benefit product benefits' do
        expect(batch.get_benefits).to eq(agreement_benefit.product_benefits)
      end
    end

    describe '#dependent_ids' do
      let!(:batch_dependent) { create(:batch_dependent, batch: batch) }

      it 'returns dependent ids' do
        expect(batch.dependent_ids).to include(batch_dependent.member_dependent_id)
      end
    end

    describe '#beneficiary_ids' do
      let!(:batch_beneficiary) { create(:batch_beneficiary, batch: batch) }

      it 'returns beneficiary ids' do
        expect(batch.beneficiary_ids).to include(batch_beneficiary.member_dependent_id)
      end
    end

    describe '#dependents_premium' do
      let!(:batch_dependent1) { create(:batch_dependent, batch: batch, premium: 500) }
      let!(:batch_dependent2) { create(:batch_dependent, batch: batch, premium: 300) }

      it 'sums dependent premiums' do
        expect(batch.dependents_premium).to eq(800)
      end
    end

    describe '#dependents_manual_premium' do
      let!(:batch_dependent1) { create(:batch_dependent, batch: batch, manual_premium: 500) }
      let!(:batch_dependent2) { create(:batch_dependent, batch: batch, manual_premium: 300) }

      it 'sums dependent manual premiums' do
        expect(batch.dependents_manual_premium).to eq(800)
      end
    end

    describe '#get_group_remit' do
      let(:group_remit) { create(:group_remit) }

      before do
        batch.group_remits << group_remit
      end

      it 'returns the group remit' do
        expect(batch.get_group_remit).to eq(group_remit)
      end
    end

    describe '#get_terms' do
      context 'when terms is present' do
        before do
          batch.terms = 12
        end

        it 'returns the terms' do
          expect(batch.get_terms).to eq(12)
        end
      end

      context 'when terms is nil' do
        before do
          batch.terms = nil
        end

        it 'calculates terms from dates' do
          batch.effectivity_date = Date.new(2024, 1, 15)
          batch.expiry_date = Date.new(2024, 12, 15)
          expect(batch.get_terms).to be_present
        end
      end
    end

    describe '#denied_dependents' do
      let(:user) { create(:employee) }
      let!(:batch_dependent) { create(:batch_dependent, batch: batch) }

      it 'processes denied dependents' do
        expect { batch.denied_dependents(user) }.not_to raise_error
      end
    end

    describe '#accept_insurance' do
      it 'changes insurance status to approved' do
        batch.accept_insurance
        expect(batch.insurance_status).to eq('approved')
      end
    end

    describe '#check_eff_and_exp_dates' do
      context 'when dates are valid' do
        before do
          batch.effectivity_date = Date.new(2024, 1, 15)
          batch.expiry_date = Date.new(2024, 12, 15)
        end

        it 'does not add errors' do
          batch.check_eff_and_exp_dates
          expect(batch.errors).to be_empty
        end
      end

      context 'when expiry date is before effectivity date' do
        before do
          batch.effectivity_date = Date.new(2024, 12, 15)
          batch.expiry_date = Date.new(2024, 1, 15)
        end

        it 'adds an error' do
          batch.check_eff_and_exp_dates
          expect(batch.errors[:expiry_date]).to include('must be after effectivity date')
        end
      end
    end

    describe '#check_expiry_date' do
      context 'when expiry date is before effectivity date' do
        before do
          batch.effectivity_date = Date.new(2024, 12, 15)
          batch.expiry_date = Date.new(2024, 1, 15)
        end

        it 'adds an error' do
          batch.check_expiry_date
          expect(batch.errors[:expiry_date]).to include('must be after effectivity date')
        end
      end
    end
  end

  describe 'ransackable attributes' do
    it 'includes custom attributes' do
      expect(Batch.ransackable_attributes).to include('name', 'insurance_status')
    end
  end

  describe 'aliases' do
    it 'aliases health_declaration to batch_health_decs' do
      expect(batch.health_declaration).to eq(batch.batch_health_decs)
    end

    it 'aliases remarks to batch_remarks' do
      expect(batch.remarks).to eq(batch.batch_remarks)
    end
  end
end

require 'rails_helper'

RSpec.describe Agreement, type: :model do
  let(:cooperative) { create(:cooperative) }
  let(:plan) { create(:plan) }
  let(:agent) { create(:agent) }
  let(:team) { create(:team) }
  let(:creator) { create(:user) }
  let(:editor) { create(:user) }

  let(:agreement) do
    create(:agreement,
      cooperative: cooperative,
      plan: plan,
      agent: agent,
      team: team,
      creator: creator,
      editor: editor,
      entry_age_from: 18,
      entry_age_to: 65,
      exit_age: 70,
      contestability: 2,
      nel: 1,
      nml: 1,
      anniversary_type: 'Single',
      coop_sf: 10.0,
      agent_sf: 5.0,
      minimum_participation: 100
    )
  end

  describe 'associations' do
    it { should belong_to(:plan).optional }
    it { should belong_to(:agent).optional }
    it { should belong_to(:cooperative).optional }
    it { should belong_to(:team).optional }
    it { should belong_to(:creator).optional }
    it { should belong_to(:editor).optional }

    it { should have_one(:geo_region).through(:cooperative) }
    it { should have_one(:branch).through(:geo_region) }
    it { should have_many(:agreement_benefits).dependent(:destroy) }
    it { should have_many(:product_benefits).through(:agreement_benefits) }
    it { should have_many(:benefits).through(:product_benefits) }
    it { should have_many(:emp_agreements).dependent(:destroy) }
    it { should have_many(:employees).through(:emp_agreements) }
    it { should have_many(:teams).through(:emp_agreements) }
    it { should have_many(:group_remits) }
    it { should have_many(:process_claims).dependent(:destroy) }
    it { should have_many(:claim_type_agreements).dependent(:destroy) }
    it { should have_many(:anniversaries).dependent(:destroy) }
    it { should have_many(:agreements_coop_members) }
    it { should have_many(:coop_members).through(:agreements_coop_members) }
    it { should have_many(:loan_rates).dependent(:destroy) }
    it { should have_many(:special_arrangements).dependent(:destroy) }
    it { should have_many(:denied_members) }
    it { should have_one(:agreement_proposal).dependent(:destroy) }
    it { should have_one(:group_proposal).through(:agreement_proposal) }
    it { should have_many(:targets).through(:agent) }
    it { should have_many(:plans) }

    it { should accept_nested_attributes_for(:agreement_benefits) }
    it { should accept_nested_attributes_for(:loan_rates) }
    it { should accept_nested_attributes_for(:special_arrangements) }
    it { should accept_nested_attributes_for(:emp_agreements) }
  end

  describe 'validations' do
    it { should validate_presence_of(:cooperative_id) }
    it { should validate_presence_of(:plan_id) }

    context 'when group_insurance?' do
      before do
        allow(agreement).to receive(:group_insurance?).and_return(true)
      end

      it { should validate_presence_of(:entry_age_from) }
      it { should validate_presence_of(:entry_age_to) }
      it { should validate_presence_of(:exit_age) }
      it { should validate_presence_of(:contestability) }
      it { should validate_presence_of(:nel) }
      it { should validate_presence_of(:nml) }
      it { should validate_presence_of(:anniversary_type) }
      it { should validate_presence_of(:coop_sf) }
      it { should validate_presence_of(:agent_sf) }
      it { should validate_presence_of(:minimum_participation) }
    end
  end

  describe 'constants' do
    it 'defines Comm_type' do
      expect(Agreement::Comm_type).to eq(['Gross Commission', 'Net Commission'])
    end

    it 'defines Anniversary' do
      expect(Agreement::Anniversary).to eq(['Single', 'Multiple', '12 Months'])
    end
  end

  describe 'scopes' do
    let!(:agreement_with_moa) { create(:agreement, moa_no: 'MOA123') }
    let!(:agreement_without_moa) { create(:agreement, moa_no: 'ABC456') }
    let!(:gyrt_plan) { create(:plan, acronym: 'GYRT') }
    let!(:lppi_plan) { create(:plan, acronym: 'LPPI') }
    let!(:sii_plan) { create(:plan, acronym: 'SII') }
    let!(:gyrt_agreement) { create(:agreement, plan: gyrt_plan) }
    let!(:lppi_agreement) { create(:agreement, plan: lppi_plan) }
    let!(:sii_agreement) { create(:agreement, plan: sii_plan) }

    describe '.with_moa_like' do
      it 'filters agreements by MOA number' do
        expect(Agreement.with_moa_like('MOA')).to include(agreement_with_moa)
        expect(Agreement.with_moa_like('MOA')).not_to include(agreement_without_moa)
      end
    end

    describe '.gyrts' do
      it 'returns GYRT agreements' do
        expect(Agreement.gyrts).to include(gyrt_agreement)
        expect(Agreement.gyrts).not_to include(lppi_agreement, sii_agreement)
      end
    end

    describe '.lppis' do
      it 'returns LPPI agreements' do
        expect(Agreement.lppis).to include(lppi_agreement)
        expect(Agreement.lppis).not_to include(gyrt_agreement, sii_agreement)
      end
    end

    describe '.no_rates' do
      it 'returns agreements without rates' do
        expect(Agreement.no_rates).to be_a(ActiveRecord::Relation)
      end
    end

    describe '.with_rates' do
      it 'returns agreements with rates' do
        expect(Agreement.with_rates).to be_a(ActiveRecord::Relation)
      end
    end

    describe '.per_territory' do
      let(:qc_user) { create(:employee, department_id: 30) }
      let(:ilo_user) { create(:employee, department_id: 31) }
      let(:dvo_user) { create(:employee, department_id: 32) }

      it 'filters by territory based on user department' do
        expect(Agreement.per_territory(qc_user)).to be_a(ActiveRecord::Relation)
        expect(Agreement.per_territory(ilo_user)).to be_a(ActiveRecord::Relation)
        expect(Agreement.per_territory(dvo_user)).to be_a(ActiveRecord::Relation)
      end
    end
  end

  describe 'instance methods' do
    describe '#to_s' do
      context 'when moa_name is present' do
        before do
          agreement.moa_name = 'Test MOA'
        end

        it 'returns plan and MOA name' do
          expect(agreement.to_s).to include(plan.to_s)
          expect(agreement.to_s).to include('Test MOA')
        end
      end

      context 'when moa_name is blank' do
        before do
          agreement.moa_name = nil
        end

        it 'returns only plan' do
          expect(agreement.to_s).to eq(plan.to_s)
        end
      end
    end

    describe '#coop_name' do
      it 'returns cooperative name and plan acronym' do
        cooperative.name = 'Test Coop'
        plan.acronym = 'LPPI'
        expect(agreement.coop_name).to eq('Test Coop - LPPI')
      end
    end

    describe '#add_units' do
      let(:plan_unit) { create(:plan_unit, plan: plan) }

      it 'adds units to the agreement' do
        expect { agreement.add_units(plan_unit) }.not_to raise_error
      end
    end

    describe '#anniversary_type_12_months?' do
      context 'when anniversary_type is nil' do
        before do
          agreement.anniversary_type = nil
        end

        it 'returns true' do
          expect(agreement.anniversary_type_12_months?).to be true
        end
      end

      context 'when anniversary_type is "12 months"' do
        before do
          agreement.anniversary_type = '12 months'
        end

        it 'returns true' do
          expect(agreement.anniversary_type_12_months?).to be true
        end
      end

      context 'when anniversary_type is "Single"' do
        before do
          agreement.anniversary_type = 'Single'
        end

        it 'returns false' do
          expect(agreement.anniversary_type_12_months?).to be false
        end
      end
    end

    describe '#anniversary_type_single?' do
      context 'when anniversary_type is "Single"' do
        before do
          agreement.anniversary_type = 'Single'
        end

        it 'returns true' do
          expect(agreement.anniversary_type_single?).to be true
        end
      end

      context 'when anniversary_type is "Multiple"' do
        before do
          agreement.anniversary_type = 'Multiple'
        end

        it 'returns false' do
          expect(agreement.anniversary_type_single?).to be false
        end
      end
    end

    describe '#gyrt_ranking?' do
      context 'when plan acronym is GYRTBR' do
        before do
          plan.acronym = 'GYRTBR'
        end

        it 'returns true' do
          expect(agreement.gyrt_ranking?).to be true
        end
      end

      context 'when plan acronym is GYRTFR' do
        before do
          plan.acronym = 'GYRTFR'
        end

        it 'returns true' do
          expect(agreement.gyrt_ranking?).to be true
        end
      end

      context 'when plan acronym is LPPI' do
        before do
          plan.acronym = 'LPPI'
        end

        it 'returns false' do
          expect(agreement.gyrt_ranking?).to be false
        end
      end
    end

    describe '#get_rate_min_age' do
      let!(:loan_rate1) { create(:loan_insurance_rate, agreement: agreement, min_age: 18) }
      let!(:loan_rate2) { create(:loan_insurance_rate, agreement: agreement, min_age: 25) }

      it 'returns minimum age minus 1' do
        expect(agreement.get_rate_min_age).to eq(17)
      end
    end

    describe '#get_rate_max_age' do
      let!(:loan_rate1) { create(:loan_insurance_rate, agreement: agreement, max_age: 60) }
      let!(:loan_rate2) { create(:loan_insurance_rate, agreement: agreement, max_age: 65) }

      it 'returns maximum age plus 1' do
        expect(agreement.get_rate_max_age).to eq(66)
      end
    end

    describe '#get_filtered_anniversaries' do
      let(:coop_branch_id) { 1 }
      let!(:anniversary1) { create(:anniversary, agreement: agreement) }
      let!(:anniversary2) { create(:anniversary, agreement: agreement) }

      it 'returns filtered anniversaries' do
        expect(agreement.get_filtered_anniversaries(coop_branch_id)).to be_an(Array)
      end
    end

    describe '#active_group_remits' do
      let!(:active_remit) { create(:group_remit, agreement: agreement) }
      let!(:expired_remit) { create(:group_remit, agreement: agreement, status: :expired) }

      before do
        allow(active_remit).to receive(:active?).and_return(true)
        allow(expired_remit).to receive(:active?).and_return(false)
      end

      it 'returns active group remits' do
        expect(agreement.active_group_remits).to include(active_remit)
        expect(agreement.active_group_remits).not_to include(expired_remit)
      end
    end

    describe '#expired_group_remits' do
      let!(:active_remit) { create(:group_remit, agreement: agreement) }
      let!(:expired_remit) { create(:group_remit, agreement: agreement) }

      before do
        allow(active_remit).to receive(:expired?).and_return(false)
        allow(expired_remit).to receive(:expired?).and_return(true)
      end

      it 'returns expired group remits' do
        expect(agreement.expired_group_remits).to include(expired_remit)
        expect(agreement.expired_group_remits).not_to include(active_remit)
      end
    end

    describe '#renewed_group_remits' do
      let!(:renewed_remit) { create(:group_remit, agreement: agreement, status: :renewed) }
      let!(:pending_remit) { create(:group_remit, agreement: agreement, status: :pending) }

      it 'returns renewed group remits' do
        expect(agreement.renewed_group_remits).to include(renewed_remit)
        expect(agreement.renewed_group_remits).not_to include(pending_remit)
      end
    end

    describe '#get_current_batch_remit' do
      context 'when anniversary_type is 12 months' do
        before do
          agreement.anniversary_type = '12 months'
        end

        it 'returns current batch remit' do
          expect(agreement.get_current_batch_remit).to be_a(GroupRemit)
        end
      end
    end

    describe '#group_insurance?' do
      context 'when plan acronym includes GYRT' do
        before do
          plan.acronym = 'GYRT'
        end

        it 'returns true' do
          expect(agreement.group_insurance?).to be true
        end
      end

      context 'when plan acronym is LPPI' do
        before do
          plan.acronym = 'LPPI'
        end

        it 'returns false' do
          expect(agreement.group_insurance?).to be false
        end
      end
    end

    describe '#check_dependents?' do
      let!(:agreement_benefit) { create(:agreement_benefit, agreement: agreement, insured_type: :principal, with_dependent: true) }

      it 'returns true when principal benefit has dependents' do
        expect(agreement.check_dependents?).to be true
      end
    end
  end

  describe 'class methods' do
    describe '.check_agreement' do
      it 'checks agreement existence' do
        expect(Agreement.check_agreement(cooperative, plan)).to be_a(Agreement)
      end
    end

    describe '.get_team_agreements' do
      let(:current_user) { create(:employee) }

      it 'returns team agreements' do
        expect(Agreement.get_team_agreements(current_user)).to be_a(ActiveRecord::Relation)
      end
    end

    describe '.filtered' do
      let(:params) { { cooperative_id: cooperative.id } }

      it 'filters agreements by params' do
        expect(Agreement.filtered(params)).to be_a(ActiveRecord::Relation)
      end
    end

    describe '.agreement_init' do
      let(:coop) { cooperative }
      let(:agreements) { { cooperative.id => agreement } }

      it 'initializes agreement' do
        expect(Agreement.agreement_init(coop, agreements)).to be_a(Agreement)
      end
    end
  end

  describe 'ransackable attributes' do
    it 'includes custom attributes' do
      expect(Agreement.ransackable_attributes).to include('name')
    end
  end

  describe 'ransackable associations' do
    it 'includes custom associations' do
      expect(Agreement.ransackable_associations).to include('cooperative')
    end
  end

  describe 'ransack aliases' do
    it 'defines agreement_cooperative_name alias' do
      expect(Agreement.ransack_alias?(:agreement_cooperative_name)).to be true
    end
  end

  describe 'delegations' do
    it 'delegates acronym to plan' do
      plan.acronym = 'LPPI'
      expect(agreement.plan_acronym).to eq('LPPI')
    end
  end

  describe 'paper trail' do
    it 'has paper trail enabled' do
      expect(Agreement).to respond_to(:paper_trail)
    end
  end

  describe 'file upload' do
    it 'mounts masterlists uploader' do
      expect(Agreement).to respond_to(:masterlists)
    end
  end
end

require 'rails_helper'

RSpec.describe ProcessCoverage, type: :model do
  let(:cooperative) { create(:cooperative) }
  let(:plan) { create(:plan) }
  let(:agreement) { create(:agreement, cooperative: cooperative, plan: plan) }
  let(:group_remit) { create(:group_remit, agreement: agreement) }
  let(:processor) { create(:employee) }
  let(:branch) { create(:branch) }

  let(:process_coverage) do
    create(:process_coverage,
      group_remit: group_remit,
      processor: processor,
      branch: branch,
      status: :for_process
    )
  end

  describe 'associations' do
    it { should belong_to(:group_remit) }
    it { should belong_to(:processor).optional }
    it { should belong_to(:branch).optional }

    it { should have_many(:notifications).dependent(:destroy) }
    it { should have_many(:coverage_notifications).dependent(:destroy) }
  end

  describe 'enums' do
    it { should define_enum_for(:status).with_values(
      for_process: 0,
      for_approval: 1,
      approved: 2,
      denied: 3,
      for_reprocess: 4
    ) }
  end

  describe 'MeiliSearch integration' do
    it 'includes MeiliSearch::Rails' do
      expect(ProcessCoverage).to include(MeiliSearch::Rails)
    end

    it 'extends Pagy::Meilisearch' do
      expect(ProcessCoverage).to respond_to(:meilisearch)
    end
  end

  describe 'instance methods' do
    describe '#to_s' do
      it 'returns the group remit name' do
        group_remit.name = 'Test Group Remit'
        expect(process_coverage.to_s).to eq('Test Group Remit')
      end
    end

    describe '#for_transmittal' do
      it 'returns formatted transmittal string' do
        group_remit.name = 'Test Remit'
        cooperative.name = 'Test Coop'
        expect(process_coverage.for_transmittal).to eq("PS #{process_coverage.id} - Test Remit - Test Coop")
      end
    end

    describe '#set_default_attributes' do
      it 'sets status to for_process' do
        process_coverage.status = :approved
        process_coverage.set_default_attributes
        expect(process_coverage.status).to eq('for_process')
      end
    end

    describe '#count_members' do
      let!(:batch1) { create(:batch, group_remits: [group_remit]) }
      let!(:batch2) { create(:batch, group_remits: [group_remit]) }

      it 'counts members by type' do
        expect(process_coverage.count_members('principal')).to eq(2)
      end
    end

    describe '#get_batch_dep' do
      let!(:batch_dependent) { create(:batch_dependent, batch: create(:batch, group_remits: [group_remit])) }

      it 'returns batch dependents by type' do
        expect(process_coverage.get_batch_dep('dependent', 'approved')).to include(batch_dependent)
      end
    end

    describe '#count_approved' do
      let!(:batch1) { create(:batch, group_remits: [group_remit], insurance_status: :approved) }
      let!(:batch2) { create(:batch, group_remits: [group_remit], insurance_status: :approved) }
      let!(:batch3) { create(:batch, group_remits: [group_remit], insurance_status: :denied) }

      it 'counts approved batches by type' do
        expect(process_coverage.count_approved('principal', 'approved')).to eq(2)
      end
    end

    describe '#count_denied' do
      let!(:batch1) { create(:batch, group_remits: [group_remit], insurance_status: :denied) }
      let!(:batch2) { create(:batch, group_remits: [group_remit], insurance_status: :denied) }
      let!(:batch3) { create(:batch, group_remits: [group_remit], insurance_status: :approved) }

      it 'counts denied batches by type' do
        expect(process_coverage.count_denied('principal', 'denied')).to eq(2)
      end
    end

    describe '#count_pending' do
      let!(:batch1) { create(:batch, group_remits: [group_remit], insurance_status: :pending) }
      let!(:batch2) { create(:batch, group_remits: [group_remit], insurance_status: :pending) }
      let!(:batch3) { create(:batch, group_remits: [group_remit], insurance_status: :approved) }

      it 'counts pending batches by type' do
        expect(process_coverage.count_pending('principal', 'pending')).to eq(2)
      end
    end

    describe '#get_plan_acronym' do
      it 'returns the plan acronym' do
        plan.acronym = 'LPPI'
        expect(process_coverage.get_plan_acronym).to eq('LPPI')
      end
    end

    describe '#get_plan' do
      it 'returns the plan' do
        expect(process_coverage.get_plan).to eq(plan)
      end
    end

    describe '#count_regular_batches' do
      let!(:batch1) { create(:batch, group_remits: [group_remit], age: 25) }
      let!(:batch2) { create(:batch, group_remits: [group_remit], age: 35) }
      let!(:batch3) { create(:batch, group_remits: [group_remit], age: 70) }

      it 'counts batches within age range' do
        expect(process_coverage.count_regular_batches(18..65)).to eq(2)
      end
    end

    describe '#count_overage_batches' do
      let!(:batch1) { create(:batch, group_remits: [group_remit], age: 25) }
      let!(:batch2) { create(:batch, group_remits: [group_remit], age: 70) }
      let!(:batch3) { create(:batch, group_remits: [group_remit], age: 75) }

      it 'counts batches with age 66 and above' do
        expect(process_coverage.count_overage_batches).to eq(2)
      end
    end

    describe '#sum_batches_loan_amount' do
      let!(:batch1) { create(:batch, group_remits: [group_remit], insurance_status: :approved, loan_amount: 100000) }
      let!(:batch2) { create(:batch, group_remits: [group_remit], insurance_status: :approved, loan_amount: 200000) }
      let!(:batch3) { create(:batch, group_remits: [group_remit], insurance_status: :denied, loan_amount: 50000) }

      it 'sums loan amounts of approved batches' do
        expect(process_coverage.sum_batches_loan_amount).to eq(300000)
      end
    end

    describe '#sum_batches_service_fee' do
      let!(:batch1) { create(:batch, group_remits: [group_remit], insurance_status: :approved, coop_sf_amount: 1000) }
      let!(:batch2) { create(:batch, group_remits: [group_remit], insurance_status: :approved, coop_sf_amount: 2000) }
      let!(:batch3) { create(:batch, group_remits: [group_remit], insurance_status: :denied, coop_sf_amount: 500) }

      it 'sums service fees of approved batches' do
        expect(process_coverage.sum_batches_service_fee).to eq(3000)
      end
    end

    describe '#sum_denied_batches_prem' do
      let!(:batch1) { create(:batch, group_remits: [group_remit], insurance_status: :denied, premium: 1000) }
      let!(:batch2) { create(:batch, group_remits: [group_remit], insurance_status: :denied, premium: 2000) }
      let!(:batch3) { create(:batch, group_remits: [group_remit], insurance_status: :approved, premium: 500) }

      it 'sums premiums of denied batches' do
        expect(process_coverage.sum_denied_batches_prem).to eq(3000.0)
      end
    end

    describe '#sum_denied_batches_sf' do
      let!(:batch1) { create(:batch, group_remits: [group_remit], insurance_status: :denied, coop_sf_amount: 100) }
      let!(:batch2) { create(:batch, group_remits: [group_remit], insurance_status: :denied, coop_sf_amount: 200) }
      let!(:batch3) { create(:batch, group_remits: [group_remit], insurance_status: :approved, coop_sf_amount: 50) }

      it 'sums service fees of denied batches' do
        expect(process_coverage.sum_denied_batches_sf).to eq(300.0)
      end
    end

    describe '#get_principal_prem' do
      let!(:batch1) { create(:batch, group_remits: [group_remit], insurance_status: :approved, premium: 1000) }
      let!(:batch2) { create(:batch, group_remits: [group_remit], insurance_status: :approved, premium: 2000) }
      let!(:batch3) { create(:batch, group_remits: [group_remit], insurance_status: :denied, premium: 500) }

      it 'sums premiums of approved batches' do
        expect(process_coverage.get_principal_prem).to eq(3000)
      end
    end

    describe '#get_lppi_effective' do
      let!(:batch1) { create(:batch, group_remits: [group_remit], effectivity_date: Date.new(2024, 1, 15)) }
      let!(:batch2) { create(:batch, group_remits: [group_remit], effectivity_date: Date.new(2024, 1, 10)) }

      it 'returns the earliest effectivity date' do
        expect(process_coverage.get_lppi_effective).to eq(Date.new(2024, 1, 10))
      end
    end

    describe '#get_lppi_expiry' do
      let!(:batch1) { create(:batch, group_remits: [group_remit], expiry_date: Date.new(2024, 12, 15)) }
      let!(:batch2) { create(:batch, group_remits: [group_remit], expiry_date: Date.new(2024, 12, 20)) }

      it 'returns the latest expiry date' do
        expect(process_coverage.get_lppi_expiry).to eq(Date.new(2024, 12, 20))
      end
    end

    describe '#check_approver' do
      context 'when process_date is nil and evaluate_date is present' do
        before do
          process_coverage.process_date = nil
          process_coverage.evaluate_date = Date.current
        end

        it 'returns true' do
          expect(process_coverage.check_approver).to be true
        end
      end

      context 'when process_date is present' do
        before do
          process_coverage.process_date = Date.current
          process_coverage.evaluate_date = Date.current
        end

        it 'returns false' do
          expect(process_coverage.check_approver).to be false
        end
      end
    end

    describe '#approval' do
      let(:current_user) { create(:employee) }

      context 'when user is analyst' do
        before do
          allow(current_user).to receive(:analyst?).and_return(true)
        end

        it 'updates status to approved' do
          process_coverage.approval(current_user)
          expect(process_coverage.status).to eq('approved')
        end

        it 'sets process_date' do
          process_coverage.approval(current_user)
          expect(process_coverage.process_date).to be_present
        end
      end

      context 'when user is not analyst' do
        before do
          allow(current_user).to receive(:analyst?).and_return(false)
        end

        it 'updates status to for_approval' do
          process_coverage.approval(current_user)
          expect(process_coverage.status).to eq('for_approval')
        end
      end
    end

    describe '#create_invoice_request' do
      it 'creates an invoice request within a transaction' do
        expect { process_coverage.create_invoice_request }.to change { LifeInvoiceRequest.count }.by(1)
      end
    end

    describe '#update_reprocess' do
      let(:current_user) { create(:employee) }

      context 'when user is analyst' do
        before do
          allow(current_user).to receive(:analyst?).and_return(true)
        end

        it 'updates status to for_reprocess' do
          process_coverage.update_reprocess(current_user)
          expect(process_coverage.status).to eq('for_reprocess')
        end
      end
    end

    describe '#user_checking_action?' do
      let(:current_user) { create(:employee) }

      context 'when user is analyst' do
        before do
          allow(current_user).to receive(:analyst?).and_return(true)
        end

        it 'returns true' do
          expect(process_coverage.user_checking_action?(current_user)).to be true
        end
      end

      context 'when user is not analyst' do
        before do
          allow(current_user).to receive(:analyst?).and_return(false)
        end

        it 'returns false' do
          expect(process_coverage.user_checking_action?(current_user)).to be false
        end
      end
    end
  end

  describe 'class methods' do
    describe '.analyst_get_reports' do
      let(:current_user) { create(:employee) }
      let(:date_from) { Date.new(2024, 1, 1) }
      let(:date_to) { Date.new(2024, 12, 31) }

      it 'returns reports based on type' do
        expect(ProcessCoverage.analyst_get_reports('summary', date_from, date_to, current_user)).to be_a(ActiveRecord::Relation)
      end
    end

    describe '.team_process_coverages' do
      let(:team) { create(:team) }
      let(:current_user) { create(:employee, branch: branch) }

      it 'returns process coverages for team' do
        expect(ProcessCoverage.team_process_coverages(team, current_user)).to be_a(ActiveRecord::Relation)
      end
    end

    describe '.team_pc_for_approval' do
      let(:team) { create(:team) }
      let(:current_user) { create(:employee, branch: branch) }

      it 'returns process coverages for approval' do
        expect(ProcessCoverage.team_pc_for_approval(team, current_user)).to be_a(ActiveRecord::Relation)
      end
    end

    describe '.filter_cov_list' do
      let(:current_user) { create(:employee) }
      let(:cov_type) { 'summary' }
      let(:start_date) { Date.new(2024, 1, 1) }
      let(:end_date) { Date.new(2024, 12, 31) }

      it 'filters coverage list' do
        expect(ProcessCoverage.filter_cov_list(current_user, cov_type, start_date, end_date)).to be_a(ActiveRecord::Relation)
      end
    end

    describe '.for_head_approvals' do
      let(:user) { create(:employee) }

      it 'returns process coverages for head approval' do
        expect(ProcessCoverage.for_head_approvals(user)).to be_a(ActiveRecord::Relation)
      end
    end

    describe '.for_vp_approvals' do
      let(:user) { create(:employee) }

      it 'returns process coverages for VP approval' do
        expect(ProcessCoverage.for_vp_approvals(user)).to be_a(ActiveRecord::Relation)
      end
    end

    describe '.get_reports' do
      let(:current_user) { create(:employee) }
      let(:date_from) { Date.new(2024, 1, 1) }
      let(:date_to) { Date.new(2024, 12, 31) }

      it 'returns reports based on type' do
        expect(ProcessCoverage.get_reports('summary', date_from, date_to, current_user)).to be_a(ActiveRecord::Relation)
      end
    end

    describe '.get_analyst_approved_pcs' do
      let(:current_user) { create(:employee) }
      let(:pc_ids) { [1, 2, 3] }

      it 'returns approved process coverages for analyst' do
        expect(ProcessCoverage.get_analyst_approved_pcs(current_user, pc_ids)).to be_a(ActiveRecord::Relation)
      end
    end
  end
end

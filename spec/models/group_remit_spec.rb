require 'rails_helper'

RSpec.describe GroupRemit, type: :model do
  let(:cooperative) { create(:cooperative) }
  let(:plan) { create(:plan) }
  let(:agreement) { create(:agreement, cooperative: cooperative, plan: plan) }
  let(:coop_branch) { create(:coop_branch) }
  let(:anniversary) { create(:anniversary) }
  let(:employee) { create(:employee) }

  let(:group_remit) do
    create(:group_remit,
      agreement: agreement,
      coop_branch: coop_branch,
      anniversary: anniversary,
      creator: employee,
      status: :pending
    )
  end

  describe 'associations' do
    it { should belong_to(:agreement).optional }
    it { should belong_to(:coop_branch).optional }
    it { should belong_to(:anniversary).optional }
    it { should belong_to(:creator).optional }

    it { should have_many(:reference_receipt_group_remits).dependent(:destroy) }
    it { should have_many(:reference_receipts).through(:reference_receipt_group_remits) }
    it { should have_many(:coop_input_statuses).dependent(:destroy) }
    it { should have_many(:batch_input_statuses) }
    it { should have_many(:remarks).dependent(:destroy) }
    it { should have_many(:batch_group_remits) }
    it { should have_many(:batches).through(:batch_group_remits) }
    it { should have_many(:claim_coverages).through(:batches) }
    it { should have_many(:denied_members).dependent(:destroy) }
    it { should have_many(:payments).dependent(:destroy) }
    it { should have_many(:loan_batches).dependent(:destroy) }
    it { should have_many(:transmittable_ors) }
    it { should have_many(:transmittals).through(:transmittable_ors) }
    it { should have_many(:cashier_entries) }
    it { should have_one(:process_coverage).dependent(:destroy) }
    it { should have_one(:progress_tracker).dependent(:destroy) }

    it { should accept_nested_attributes_for(:payments) }
  end

  describe 'validations' do
    context 'on create' do
      it { should validate_presence_of(:coop_branch) }
    end
  end

  describe 'enums' do
    it { should define_enum_for(:status).with_values(
      pending: 0,
      under_review: 1,
      for_payment: 2,
      payment_verification: 3,
      paid: 4,
      for_renewal: 5,
      expired: 6,
      with_pending_members: 7,
      with_substandard_members: 8,
      reupload_payment: 9,
      deleted: 10
    ) }

    it { should define_enum_for(:refund_status).with_values(
      unrefunded: 0,
      ready_for_refund: 1,
      refunded: 2
    ) }
  end

  describe 'scopes' do
    let!(:transmitted_remit) { create(:group_remit, :with_transmittal) }
    let!(:untransmitted_remit) { create(:group_remit) }
    let!(:batch_remit) { create(:group_remit, type: 'BatchRemit') }
    let!(:loan_remit) { create(:group_remit, type: 'LoanInsurance::GroupRemit') }
    let!(:remittance) { create(:group_remit, type: 'Remittance') }

    describe '.untransmitted' do
      it 'returns group remits without transmittals' do
        expect(GroupRemit.untransmitted).to include(untransmitted_remit)
        expect(GroupRemit.untransmitted).not_to include(transmitted_remit)
      end
    end

    describe '.batch_remits' do
      it 'returns only batch remits' do
        expect(GroupRemit.batch_remits).to include(batch_remit)
        expect(GroupRemit.batch_remits).not_to include(loan_remit, remittance)
      end
    end

    describe '.loan_remits' do
      it 'returns only loan insurance remits' do
        expect(GroupRemit.loan_remits).to include(loan_remit)
        expect(GroupRemit.loan_remits).not_to include(batch_remit, remittance)
      end
    end

    describe '.remittances' do
      it 'returns only remittances' do
        expect(GroupRemit.remittances).to include(remittance)
        expect(GroupRemit.remittances).not_to include(batch_remit, loan_remit)
      end
    end

    describe '.for_renewal_or_pending_remittances' do
      let(:coop_user) { create(:coop_user) }
      let(:mis_user) { create(:employee) }

      before do
        create(:group_remit, type: 'Remittance', status: :pending, coop_branch: coop_user.coop_branch)
        create(:group_remit, type: 'Remittance', status: :for_renewal, mis_user: mis_user.id, mis_entry: true)
      end

      it 'filters by user type and status' do
        expect(GroupRemit.for_renewal_or_pending_remittances(coop_user)).to have_attributes(coop_branch: coop_user.coop_branch)
        expect(GroupRemit.for_renewal_or_pending_remittances(mis_user)).to have_attributes(mis_user: mis_user.id)
      end
    end
  end

  describe 'instance methods' do
    describe '#to_s' do
      context 'when name is present' do
        it 'returns the name' do
          group_remit.name = 'Test Remit'
          expect(group_remit.to_s).to eq('Test Remit')
        end
      end

      context 'when name is blank' do
        it 'returns the official receipt' do
          group_remit.name = nil
          group_remit.official_receipt = 'OR123'
          expect(group_remit.to_s).to eq('OR123')
        end
      end
    end

    describe '#receipt' do
      context 'when official_receipt is present' do
        it 'returns official_receipt' do
          group_remit.official_receipt = 'OR123'
          expect(group_remit.receipt).to eq('OR123')
        end
      end

      context 'when official_receipt is nil but cashier_entries exist' do
        let(:cashier_entry) { create(:treasury_cashier_entry, or_no: 'CE456') }

        before do
          group_remit.official_receipt = nil
          group_remit.cashier_entries << cashier_entry
        end

        it 'returns cashier entry or_no' do
          expect(group_remit.receipt).to eq('CE456')
        end
      end
    end

    describe '#receipt_date' do
      context 'when or_date is present' do
        it 'returns or_date' do
          group_remit.or_date = Date.new(2024, 1, 15)
          expect(group_remit.receipt_date).to eq(Date.new(2024, 1, 15))
        end
      end

      context 'when or_date is nil but cashier_entries exist' do
        let(:cashier_entry) { create(:treasury_cashier_entry, or_date: Date.new(2024, 1, 20)) }

        before do
          group_remit.or_date = nil
          group_remit.cashier_entries << cashier_entry
        end

        it 'returns cashier entry or_date' do
          expect(group_remit.receipt_date).to eq(Date.new(2024, 1, 20))
        end
      end
    end

    describe '#plan_acronym' do
      it 'returns the plan acronym' do
        plan.acronym = 'LPPI'
        expect(group_remit.plan_acronym).to eq('LPPI')
      end
    end

    describe '#show_ors' do
      let(:cashier_entry1) { create(:treasury_cashier_entry, or_no: 'OR001', or_date: Date.new(2024, 1, 15)) }
      let(:cashier_entry2) { create(:treasury_cashier_entry, or_no: 'OR002', or_date: Date.new(2024, 1, 20)) }

      before do
        group_remit.cashier_entries << [cashier_entry1, cashier_entry2]
      end

      it 'returns formatted OR strings' do
        expected = 'OR001 (01-15-2024), OR002 (01-20-2024)'
        expect(group_remit.show_ors).to eq(expected)
      end
    end

    describe '#renew' do
      let(:current_user) { create(:employee) }

      it 'creates a new group remit with copied attributes' do
        new_remit = group_remit.renew(current_user)

        expect(new_remit).to be_a(GroupRemit)
        expect(new_remit.agreement).to eq(group_remit.agreement)
        expect(new_remit.creator).to eq(current_user)
        expect(new_remit.status).to eq('pending')
      end
    end

    describe '#set_under_review_status' do
      it 'changes status to under_review' do
        group_remit.set_under_review_status
        expect(group_remit.status).to eq('under_review')
      end
    end

    describe '#approve_insurance_status_of_batches' do
      let!(:batch1) { create(:batch, group_remits: [group_remit], insurance_status: :for_review) }
      let!(:batch2) { create(:batch, group_remits: [group_remit], insurance_status: :for_review) }

      it 'updates all for_review batches to approved' do
        group_remit.approve_insurance_status_of_batches
        expect(batch1.reload.insurance_status).to eq('approved')
        expect(batch2.reload.insurance_status).to eq('approved')
      end
    end

    describe '#coop_member_ids' do
      let!(:batch1) { create(:batch, group_remits: [group_remit]) }
      let!(:batch2) { create(:batch, group_remits: [group_remit]) }

      it 'returns coop member ids from batches' do
        expect(group_remit.coop_member_ids).to match_array([batch1.coop_member_id, batch2.coop_member_id])
      end
    end

    describe '#compute_gross_premium' do
      let!(:batch1) { create(:batch, group_remits: [group_remit], premium: 1000) }
      let!(:batch2) { create(:batch, group_remits: [group_remit], premium: 2000) }

      it 'calculates total premium from batches' do
        expect(group_remit.compute_gross_premium).to eq(3000)
      end
    end

    describe '#compute_net_premium' do
      before do
        allow(group_remit).to receive(:compute_gross_premium).and_return(10000)
        allow(group_remit).to receive(:compute_coop_commission).and_return(2000)
        allow(group_remit).to receive(:compute_denied_premium).and_return(500)
      end

      it 'calculates net premium correctly' do
        expect(group_remit.compute_net_premium).to eq(7500) # 10000 - 2000 - 500
      end
    end

    describe '#set_terms_and_expiry_date' do
      let(:anniversary_date) { Date.new(2024, 6, 15) }

      before do
        agreement.anniversary_type = 'monthly'
      end

      it 'sets terms and expiry date based on anniversary' do
        group_remit.set_terms_and_expiry_date(anniversary_date)
        expect(group_remit.terms).to be_present
        expect(group_remit.expiry_date).to be_present
      end
    end

    describe '#with_deficiency?' do
      context 'when batches have under_payment category' do
        let!(:batch) { create(:batch, group_remits: [group_remit], payment_category: :under_payment) }

        it 'returns true' do
          expect(group_remit.with_deficiency?).to be true
        end
      end

      context 'when no batches have under_payment category' do
        let!(:batch) { create(:batch, group_remits: [group_remit], payment_category: :regular) }

        it 'returns false' do
          expect(group_remit.with_deficiency?).to be false
        end
      end
    end

    describe '#delete_associated_batches' do
      let!(:batch1) { create(:batch, group_remits: [group_remit]) }
      let!(:batch2) { create(:batch, group_remits: [group_remit]) }

      it 'deletes all associated batches when group remit is destroyed' do
        expect { group_remit.destroy }.to change { Batch.count }.by(-2)
      end
    end
  end

  describe 'ransackable attributes' do
    it 'includes custom attributes' do
      expect(GroupRemit.ransackable_attributes).to include('name', 'official_receipt', 'id')
    end
  end

  describe 'ransackable associations' do
    it 'includes custom associations' do
      expect(GroupRemit.ransackable_associations).to include('loan_batches', 'batches')
    end
  end

  describe 'MeiliSearch integration' do
    it 'includes MeiliSearch::Rails' do
      expect(GroupRemit).to include(MeiliSearch::Rails)
    end
  end
end

class Agents::GroupRemitsController < ApplicationController
  def index
    @agent = current_user.userable
    @pagy, @batches = pagy(
                          Batch
                            .joins(coop_member: { cooperative: { agreements: :group_remits } })
                            .select(
                              "batches.*, group_remits.id AS group_remit_id" # Select group_remit_id explicitly
                            )
                            .where(group_remits: { status: 4 })  # Ensure only valid group remits
                            .where(agreements: { agent_id: @agent.id }) 
                            .where("YEAR(batches.effectivity_date) = ?", Time.current.year), 
                          items: 10
                        )
  end
end




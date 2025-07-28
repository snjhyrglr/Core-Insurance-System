class Target < ApplicationRecord
  include MeiliSearch::Rails
  extend Pagy::Meilisearch
  ActiveRecord_Relation.include Pagy::Meilisearch

  validates_presence_of :amount

  belongs_to :agent
  belongs_to :plan
  belongs_to :geo_region
  belongs_to :territory
  belongs_to :fiscal_year

  # MeiliSearch configuration
  meilisearch do
    attribute :id, :amount, :created_at, :updated_at
    attribute :agent_id, :plan_id, :geo_region_id, :territory_id, :fiscal_year_id

    # Searchable attributes for related models
    attribute :agent_name do
      agent.try(:to_s)
    end

    attribute :plan_name do
      plan.try(:name)
    end

    attribute :geo_region_name do
      geo_region.try(:name)
    end

    attribute :territory_name do
      territory.try(:name)
    end

    attribute :fiscal_year_name do
      fiscal_year.try(:name)
    end

    # Searchable attributes
    searchable_attributes [:agent_name, :plan_name, :geo_region_name, :territory_name, :fiscal_year_name]
    
    # Sortable attributes
    sortable_attributes [:amount, :created_at, :updated_at]
    
    # Filterable attributes
    filterable_attributes [:agent_id, :plan_id, :geo_region_id, :territory_id, :fiscal_year_id, :amount]
    
    # Ranking rules
    ranking_rules ['sort', 'words', 'proximity', 'attribute', 'typo', 'exactness']
  end

  # Scope for MeiliSearch import with includes
  scope :meilisearch_import, -> { includes(:agent, :plan, :geo_region, :territory, :fiscal_year) }

end

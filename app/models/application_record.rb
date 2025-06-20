class ApplicationRecord < ActiveRecord::Base
  include EmailNotifier

  primary_abstract_class
end

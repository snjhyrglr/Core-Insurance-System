# # frozen_string_literal: true

# # Security Headers Configuration
# # This file configures various security headers for your Rails application

# # Content Security Policy (CSP) - Uncomment and configure as needed
# Rails.application.configure do
#   config.content_security_policy do |policy|
#     policy.default_src :self, :https
#     policy.font_src    :self, :https, :data, 'https://cdn.jsdelivr.net', 'https://unpkg.com'
#     policy.img_src     :self, :https, :data, :blob
#     policy.object_src  :none
#     policy.script_src  :self, :https, 'https://cdn.jsdelivr.net', 'https://unpkg.com', 'https://www.google.com'
#     policy.style_src   :self, :https, 'https://cdn.jsdelivr.net', 'https://unpkg.com', :unsafe_inline
#     policy.connect_src :self, :https, :blob
#     policy.frame_src   :self
#     policy.base_uri    :self
    
#     # Report violations (uncomment in production)
#     # policy.report_uri "/csp-violation-report"
#   end

#   # Generate session nonces for permitted importmap and inline scripts
#   config.content_security_policy_nonce_generator = ->(request) { request.session.id.to_s }
#   config.content_security_policy_nonce_directives = %w(script-src)
  
#   # Report violations without enforcing the policy (uncomment for testing)
#   # config.content_security_policy_report_only = true
# end 
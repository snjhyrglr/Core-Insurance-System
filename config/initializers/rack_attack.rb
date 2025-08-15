# frozen_string_literal: true

# Rack Attack Configuration for Rate Limiting and Security
# Make sure to add 'gem "rack-attack"' to your Gemfile

# class Rack::Attack
#   # Rate limiting - limit requests per IP
#   throttle('requests by ip', limit: 300, period: 5.minutes) do |request|
#     request.ip
#   end

#   # Block suspicious user agents
#   blocklist('block suspicious user agents') do |request|
#     suspicious_agents = [
#       /bot/i, /crawler/i, /spider/i, /scraper/i,
#       /curl/i, /wget/i, /python/i, /java/i
#     ]
    
#     suspicious_agents.any? { |pattern| request.user_agent&.match?(pattern) }
#   end

#   # Block common attack patterns
#   blocklist('block attack patterns') do |request|
#     attack_patterns = [
#       /\.\./, # Path traversal
#       /<script/i, # XSS attempts
#       /union.*select/i, # SQL injection
#       /eval\(/i, # Code injection
#     ]
    
#     attack_patterns.any? { |pattern| request.path.match?(pattern) }
#   end

#   # Allowlist for admin areas (adjust as needed)
#   safelist('allow admin access') do |request|
#     request.path.start_with?('/admin') && 
#     request.env['warden']&.user&.admin?
#   end

#   # Custom response for blocked requests (using new responder method)
#   self.blocklisted_responder = lambda do |env|
#     [ 403, { 'Content-Type' => 'text/plain' }, ['Access Forbidden'] ]
#   end

#   # Custom response for throttled requests (using new responder method)
#   self.throttled_responder = lambda do |env|
#     [ 429, { 'Content-Type' => 'text/plain' }, ['Too Many Requests'] ]
#   end
# end 
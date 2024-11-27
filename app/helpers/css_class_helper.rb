module CssClassHelper
  def ps_relative_btn(color)
    "btn btn-sm btn-#{color} position-relative"
  end

  def rounded_fixed_badge(color)
    "position-absolute top-0 start-100 translate-middle badge rounded-pill bg-#{color} text-dark"
  end
end

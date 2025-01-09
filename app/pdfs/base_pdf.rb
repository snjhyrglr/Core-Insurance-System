class BasePdf < Prawn::Document

   ### PAGE SETUP ###
   def page_measurements
    @h = bounds.top # top: 769.89 ~ 385 height
    @b = bounds.bottom
    @w = bounds.right # right: 523.28 ~ 261 width
    @w2 = (@w/2) - 10 # half-width
    @w3 = @w/3
    @h2 = (bounds.top/2) - 35 # half-height
  end

  def fonts
    self.font_families.update("Roboto" => {
        :normal => Rails.root.join("app/assets/fonts/Roboto/Roboto-Regular.ttf"),
        :italic => Rails.root.join("app/assets/fonts/Roboto/Roboto-Italic.ttf"),
        :bold => Rails.root.join("app/assets/fonts/Roboto/Roboto-Bold.ttf"),
        :bold_italic => Rails.root.join("app/assets/fonts/Roboto/Roboto-BoldItalic.ttf")
        })
    font "Roboto", size: 9, leading: 150
  end
  
  def letterhead
    bounding_box([0, bounds.top], width: bounds.right, height: 75) do
      # transparent(0.5) { stroke_bounds }
      image Rails.root.join("app/assets/images/cisp_logo.jpg"), width: 65

      # bounding_box([55, bounds.top], width: (@w/2) - 55) do
      bounding_box([75, bounds.top], width: bounds.right) do
        move_down 10
        cisp_name
        move_down 2

        font_size(7.5) do
          text "#{cisp_address}", inline_format: true
        end
      end
    end
  end

  def cisp_name
    font_size(12) { text "1 COOPERATIVE INSURANCE SYSTEM OF THE PHILIPPINES (1CISP)", style: :bold, leading: 2 }
    font_size(12) { text "Life and General Insurance", style: :bold, leading: 2 }
  end

  def cisp_address
    "11 Mapagbigay corner Maunlad St., Piñahan, 1100 Quezon City"
  end

  def titles
    font_size(14) { text "UNDERWRITING NOTICE", style: :bold, align: :center }
    move_down 8
    font_size(10) do
      text "#{@view.to_longdate(@process_coverage&.process_date)}", align: :left
    end
    move_down 20
  end

  def addressee
    font_size(10) { text "#{@agreement.cooperative&.contact_person&.upcase}", style: :bold, align: :left }
    move_down 3
    font_size(10) { text "#{@agreement.cooperative&.designation&.upcase}", style: :italic, align: :left }
    move_down 5
    font_size(10) do
      text "#{@agreement.cooperative}", align: :left
    end
    move_down 3
    font_size(10) do 
      text "#{@agreement.cooperative.get_address}", style: :italic, align: :left
    end
    move_down 30
    font_size(10) { text "Dear #{@agreement.cooperative&.contact_person&.titleize},", align: :left }
    move_down 20
  end
end
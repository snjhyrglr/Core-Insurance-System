class RelationshipsController < ApplicationController
  before_action :set_relationship, only: %i[ show edit update destroy ]

  # GET /relationships
  def index
    @relationships = Relationship.all
  end

  # GET /relationships/1
  def show
  end

  # GET /relationships/new
  def new
    @relationship = Relationship.new
  end

  # GET /relationships/1/edit
  def edit
  end

  # POST /relationships
  def create
    @relationship = Relationship.new(relationship_params)

    respond_to do |format|
      if @relationship.save
        redirect_to relationships_url, notice: "Relationship was successfully created."
      else
          format.html { render :new, status: :unprocessable_entity }
          # format.html { redirect_to relationship_path(@relationship), alert: "Relationship not added" }
          format.turbo_stream { render :form_update, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /relationships/1
  def update
    if @relationship.update(relationship_params)
      redirect_to relationships_url, notice: "Relationship was successfully updated.", status: :see_other
    else
      respond_to do |format|
        # format.html { redirect_to relationship_path(@relationship), alert: "Relationship not added" }
        format.html { render :edit, status: :unprocessable_entity }
        format.turbo_stream { render :form_update, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /relationships/1
  def destroy
    @relationship.destroy
    redirect_to relationships_url, notice: "Relationship was successfully destroyed.", status: :see_other
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_relationship
      @relationship = Relationship.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def relationship_params
      params.require(:relationship).permit(:name, :description)
    end
end

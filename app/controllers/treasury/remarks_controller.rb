class Treasury::RemarksController < ApplicationController
  before_action :set_remark, only: %i[ show edit update destroy ]

  def index
    @q = Remark.ransack(params[:q])
    @remarks = @q.result(distinct: true)
  end

  def new
    @remark = Remark.new
  end

  def create
    @remark = Remark.new(remark_params)
  end

  def show
  end
end

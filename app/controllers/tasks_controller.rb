class TasksController < ApplicationController
  before_action :set_task, only: [ :show, :update, :destroy ]

  # GET /tasks
  def index
    @pagy, @tasks = pagy(current_user.tasks)
    render json: {
      tasks: @tasks,
      pagination: {
        page: @pagy.page,
        items: @pagy.limit,
        count: @pagy.count,
        pages: @pagy.pages
      }
    }
  end

  # GET /tasks/:id
  def show
    render json: @task
  end

  # POST /tasks
  def create
    @task = current_user.tasks.build(task_params)

    if @task.save
      render json: @task, status: :created, location: @task
    else
      render json: { errors: @task.errors }, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /tasks/:id
  def update
    if @task.update(task_params)
      render json: @task
    else
      render json: { errors: @task.errors }, status: :unprocessable_entity
    end
  end

  # DELETE /tasks/:id
  def destroy
    @task.destroy!
    head :no_content
  end

  private

  def set_task
    @task = current_user.tasks.find_by(id: params[:id])
    render json: { error: "Task not found" }, status: :not_found unless @task
  end

  def task_params
    params.require(:task).permit(:title, :description, :status, :due_date)
  end
end

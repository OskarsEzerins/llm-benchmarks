require 'date'

class App
  def initialize
    @books = []
    @people = []
  end

  def list_books
    if @books.empty?
      puts 'No books available'
      return
    end

    @books.each do |book|
      puts "title: #{book.title}, author: #{book.author}"
    end
  end

  def list_people
    if @people.empty?
      puts 'No one has registered'
      return
    end

    @people.each do |person|
      puts "[#{person.class}] id: #{person.id}, Name: #{person.name}, Age: #{person.age}"
    end
  end

  def create_person
    print 'Do you want to create a student(1) or a teacher(2)? [Input the number]: '
    choice = read_input

    case choice
    when '1'
      create_student
    when '2'
      create_teacher
    else
      puts 'Invalid option'
      nil
    end
  end

  def create_student
    print 'Name: '
    name = read_input
    return invalid_name unless valid_name?(name)

    print 'Age: '
    age = parse_non_negative_integer(read_input)
    return invalid_age unless age

    print 'Parent permission? [Y/N]: '
    permission = parse_permission(read_input)
    return invalid_permission unless permission

    student = Student.new(age, nil, name, parent_permission: permission)
    @people << student
    student
  end

  def create_teacher
    print 'Name: '
    name = read_input
    return invalid_name unless valid_name?(name)

    print 'Age: '
    age = parse_non_negative_integer(read_input)
    return invalid_age unless age

    print 'Specialization: '
    specialization = read_input
    specialization = 'Unknown' if specialization.nil? || specialization.empty?

    teacher = Teacher.new(age, specialization, name)
    @people << teacher
    teacher
  end

  def create_book
    print 'Title: '
    title = read_input
    return invalid_book unless title && !title.empty?

    print 'Author: '
    author = read_input
    return invalid_book unless author && !author.empty?

    book = Book.new(title, author)
    @books << book
    book
  end

  def create_rental
    if @books.empty?
      puts 'No books available'
      return
    end

    puts 'Select a book'
    @books.each_with_index do |book, index|
      puts "#{index}: #{book.title}"
    end
    book_index = parse_non_negative_integer(read_input)

    if @people.empty?
      puts 'No one has registered'
      return
    end

    puts 'Select a person'
    @people.each_with_index do |person, index|
      puts "#{index}: #{person.name}"
    end
    person_index = parse_non_negative_integer(read_input)

    unless valid_indices?(person_index, book_index)
      puts 'Invalid selection'
      return
    end

    Rental.new(Date.today, @books[book_index], @people[person_index])
  end

  def list_rentals
    print 'ID of person: '
    person_id = parse_non_negative_integer(read_input)
    person = @people.find { |candidate| candidate.id == person_id }

    unless person
      puts 'Person not found'
      return
    end

    if person.rentals.empty?
      puts 'No rentals found'
      return
    end

    person.rentals.each do |rental|
      puts "#{rental.date} - #{rental.book.title}"
    end
  end

  private

  def read_input
    input = gets
    input.nil? ? nil : input.to_s.chomp.strip
  end

  def valid_name?(name)
    !name.nil? && !name.empty?
  end

  def parse_non_negative_integer(value)
    text = value.to_s.strip
    return nil unless text.match?(/\A\d+\z/)

    text.to_i
  end

  def parse_permission(value)
    case value.to_s.strip.upcase
    when 'Y'
      true
    when 'N'
      false
    else
      nil
    end
  end

  def valid_indices?(person_index, book_index)
    person_index.is_a?(Integer) &&
      book_index.is_a?(Integer) &&
      person_index.between?(0, @people.length - 1) &&
      book_index.between?(0, @books.length - 1)
  end

  def invalid_name
    puts 'Name cannot be empty'
    nil
  end

  def invalid_age
    puts 'Invalid age'
    nil
  end

  def invalid_permission
    puts 'Invalid parent permission response'
    nil
  end

  def invalid_book
    puts 'Title and author cannot be empty'
    nil
  end
end

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} must implement #correct_name"
  end
end

class Decorator < Nameable
  attr_accessor :nameable

  def initialize(nameable)
    @nameable = nameable
  end

  def correct_name
    @nameable.correct_name
  end
end

class TrimmerDecorator < Decorator
  def correct_name
    super[0..9]
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    super.capitalize
  end
end

class Rental
  attr_accessor :date, :book, :person

  def initialize(date, book, person)
    @date = date
    @book = book
    @person = person

    book.rentals << self
    person.rentals << self
  end
end

class Book
  attr_accessor :title, :author
  attr_reader :rentals

  def initialize(title, author)
    @title = title
    @author = author
    @rentals = []
  end

  def add_rental(person, date)
    Rental.new(date, self, person)
  end
end

class Classroom
  attr_accessor :label
  attr_reader :students

  def initialize(label)
    @label = label
    @students = []
  end

  def students=(students)
    @students = students.nil? ? [] : Array(students)
  end

  def add_student(student)
    student.classroom = self
    self
  end
end

class Person < Nameable
  attr_reader :id, :name, :age, :parent_permission, :rentals

  class << self
    def next_id
      @next_id ||= 1
      current_id = @next_id
      @next_id += 1
      current_id
    end
  end

  def initialize(age = 0, name = 'Unknown', parent_permission: true)
    @id = Person.next_id
    self.name = name
    self.age = age
    self.parent_permission = parent_permission
    @rentals = []
  end

  def id=(value)
    parsed_id = parse_non_negative_integer(value)
    @id = parsed_id.nil? ? (@id || 0) : parsed_id
  end

  def name=(value)
    normalized_name = value.to_s.strip
    @name = normalized_name.empty? ? 'Unknown' : normalized_name
  end

  def age=(value)
    parsed_age = parse_non_negative_integer(value)
    @age = parsed_age.nil? ? 0 : parsed_age
  end

  def parent_permission=(value)
    @parent_permission = normalize_permission(value)
  end

  def can_use_services?
    of_age? || @parent_permission
  end

  def correct_name
    @name
  end

  def add_rental(book, date)
    Rental.new(date, book, self)
  end

  private

  def of_age?
    @age >= 18
  end

  def parse_non_negative_integer(value)
    text = value.to_s.strip
    return nil unless text.match?(/\A\d+\z/)

    text.to_i
  end

  def normalize_permission(value)
    return true if value == true
    return false if value == false || value.nil?

    %w[y yes true 1].include?(value.to_s.strip.downcase)
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom unless classroom.nil?
  end

  def classroom=(classroom)
    previous_classroom = @classroom

    if previous_classroom && !previous_classroom.equal?(classroom)
      previous_classroom.students.delete(self)
    end

    @classroom = classroom

    return if classroom.nil? || classroom.students.include?(self)

    classroom.students << self
  end

  def assign_classroom(classroom)
    self.classroom = classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end
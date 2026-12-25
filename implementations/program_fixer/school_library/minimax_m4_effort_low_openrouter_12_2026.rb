require 'date'

class App
  attr_reader :books, :people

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
      puts "Title: #{book.title}, Author: #{book.author}"
    end
  end

  def list_people
    if @people.empty?
      puts 'No one has registered'
      return
    end

    @people.each do |person|
      puts "[#{person.class}] ID: #{person.id}, Name: #{person.name}, Age: #{person.age}"
    end
  end

  def create_person
    loop do
      print 'Student (1) or Teacher (2)? '
      choice = read_line
      return if choice.nil?

      case choice.strip
      when '1'
        return create_student
      when '2'
        return create_teacher
      else
        puts 'Invalid selection. Please enter 1 or 2.'
      end
    end
  end

  def create_student
    print 'Name: '
    name = read_name
    return if name.nil?

    print 'Age: '
    age = read_age
    return if age.nil?

    print 'Parent permission? [Y/N] '
    permission = read_permission
    return if permission.nil?

    student = Student.new(age, nil, name, parent_permission: permission)
    @people << student
    student
  end

  def create_teacher
    print 'Name: '
    name = read_name
    return if name.nil?

    print 'Age: '
    age = read_age
    return if age.nil?

    print 'Specialization: '
    specialization = read_line
    return if specialization.nil?

    teacher = Teacher.new(age, specialization.strip, name)
    @people << teacher
    teacher
  end

  def create_book
    print 'Title: '
    title = read_required_value('Title')
    return if title.nil?

    print 'Author: '
    author = read_required_value('Author')
    return if author.nil?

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

    book_index = read_index(@books.length, 'book')
    return if book_index.nil?

    if @people.empty?
      puts 'No one has registered'
      return
    end

    puts 'Select a person'
    @people.each_with_index do |person, index|
      puts "#{index}: #{person.name}"
    end

    person_index = read_index(@people.length, 'person')
    return if person_index.nil?

    return unless valid_indices?(person_index, book_index)

    Rental.new(Date.today, @books[book_index], @people[person_index])
  end

  def list_rentals
    print 'ID of person: '
    input = read_line
    return if input.nil?

    person_id = parse_integer(input)
    if person_id.nil?
      puts 'Invalid ID'
      return
    end

    person = @people.find { |candidate| candidate.id == person_id }

    if person.nil?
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

  def read_line
    input = gets
    input&.chomp
  end

  def read_name
    loop do
      name = read_line
      return nil if name.nil?

      return name.strip unless name.strip.empty?

      puts 'Name cannot be empty.'
      print 'Name: '
    end
  end

  def read_required_value(label)
    loop do
      value = read_line
      return nil if value.nil?

      return value.strip unless value.strip.empty?

      puts "#{label} cannot be empty."
      print "#{label}: "
    end
  end

  def read_age
    loop do
      input = read_line
      return nil if input.nil?

      age = parse_integer(input)
      return age if age && age >= 0

      puts 'Invalid age. Please enter a non-negative integer.'
      print 'Age: '
    end
  end

  def read_permission
    loop do
      input = read_line
      return nil if input.nil?

      case input.strip.upcase
      when 'Y'
        return true
      when 'N'
        return false
      else
        puts 'Invalid response. Please enter Y or N.'
        print 'Parent permission? [Y/N] '
      end
    end
  end

  def read_index(length, type)
    loop do
      print "Enter the #{type} index: "
      input = read_line
      return nil if input.nil?

      index = parse_integer(input)
      return index if index && index >= 0 && index < length

      puts "Invalid #{type} index."
    end
  end

  def parse_integer(value)
    Integer(value.to_s.strip, 10)
  rescue ArgumentError, TypeError
    nil
  end

  def valid_indices?(person_index, book_index)
    person_index.is_a?(Integer) &&
      book_index.is_a?(Integer) &&
      person_index >= 0 &&
      person_index < @people.length &&
      book_index >= 0 &&
      book_index < @books.length
  end
end

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} must implement #correct_name"
  end
end

class Decorator < Nameable
  def initialize(nameable)
    @nameable = nameable
  end

  def correct_name
    @nameable.correct_name
  end
end

class TrimmerDecorator < Decorator
  def correct_name
    super[0, 10]
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    super.capitalize
  end
end

class Rental
  attr_reader :date, :book, :person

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
    return student if students.include?(student)

    student.classroom = self
    student
  end
end

class Person < Nameable
  attr_reader :id, :rentals, :parent_permission
  attr_accessor :name

  def initialize(name = 'Unknown', age = 0, parent_permission: true)
    @id = rand(1..1000)
    self.name = name
    self.age = age
    @parent_permission = normalize_permission(parent_permission)
    @rentals = []
  end

  def id=(value)
    @id = Integer(value)
  rescue ArgumentError, TypeError
    @id ||= 0
  end

  def age
    @age
  end

  def age=(value)
    @age = normalize_age(value)
  end

  def name=(value)
    normalized_name = value.to_s.strip
    @name = normalized_name.empty? ? 'Unknown' : normalized_name
  end

  def can_use_services?
    of_age? && @parent_permission
  end

  def correct_name
    name
  end

  def add_rental(book, date)
    Rental.new(date, book, self)
  end

  private

  def of_age?
    age >= 18
  end

  def normalize_age(value)
    age = Integer(value)
    age.negative? ? 0 : age
  rescue ArgumentError, TypeError
    0
  end

  def normalize_permission(value)
    return true if value == true

    %w[y yes true].include?(value.to_s.strip.downcase)
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom, name, parent_permission: true)
    super(name, age, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom unless classroom.nil?
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(classroom)
    @classroom = classroom
    return if classroom.nil?

    classroom.students << self unless classroom.students.include?(self)
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization, name = 'Unknown')
    super(name, age, parent_permission: true)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end
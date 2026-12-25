require 'date'

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} has not implemented method 'correct_name'"
  end
end

class Decorator < Nameable
  attr_accessor :nameable

  def initialize(nameable)
    super()
    @nameable = nameable
  end

  def correct_name
    @nameable ? @nameable.correct_name.to_s : ''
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

class Person < Nameable
  attr_reader :id, :name, :age, :parent_permission, :rentals

  @@next_id = 1

  def self.generate_id
    id = @@next_id
    @@next_id += 1
    id
  end

  def initialize(*args, parent_permission: true, **kwargs)
    assigned_id = nil
    assigned_name = 'Unknown'
    assigned_age = 0

    if args.empty? && !kwargs.empty?
      assigned_id = kwargs[:id]
      assigned_name = kwargs.fetch(:name, 'Unknown')
      assigned_age = kwargs.fetch(:age, 0)
      parent_permission = kwargs.fetch(:parent_permission, parent_permission)
    else
      case args.length
      when 0
        # Use defaults.
      when 1
        arg = args[0]
        if arg.is_a?(Integer)
          assigned_id = arg
        elsif arg.is_a?(Numeric)
          assigned_age = arg
        else
          assigned_name = arg
        end
      when 2
        first, second = args
        if first.is_a?(Integer)
          assigned_id = first
          if boolean_value?(second)
            parent_permission = second
          elsif second.is_a?(String)
            assigned_name = second
          else
            assigned_age = second
          end
        else
          assigned_name = first
          if boolean_value?(second)
            parent_permission = second
          else
            assigned_age = second
          end
        end
      else
        if args[0].is_a?(Integer)
          assigned_id = args[0]
          assigned_name = args[1]
          assigned_age = args[2]
          parent_permission = args[3] if args.length > 3 && boolean_value?(args[3])
        else
          assigned_name = args[0]
          assigned_age = args[1]
          parent_permission = args[2] if args.length > 2 && boolean_value?(args[2])
        end
      end
    end

    self.id = assigned_id
    self.name = assigned_name
    self.age = assigned_age
    self.parent_permission = parent_permission
    self.rentals = []
  end

  def id=(value)
    @id = normalize_id(value)
    @@next_id = [@@next_id, @id + 1].max
  end

  def name=(value)
    text = value.to_s.strip
    @name = text.empty? ? 'Unknown' : text
  end

  def age=(value)
    @age = normalize_age(value)
  end

  def parent_permission=(value)
    @parent_permission = normalize_permission(value)
  end

  def rentals=(value)
    @rentals = value.is_a?(Array) ? value : []
  end

  def can_use_services?
    of_age? || @parent_permission
  end

  def correct_name
    name
  end

  def add_rental(*args)
    return nil unless args.length == 2

    first, second = args
    if first.respond_to?(:title)
      book = first
      date = second
    else
      date = first
      book = second
    end

    Rental.new(date, book, self)
  end

  private

  def of_age?
    @age >= 18
  end

  def boolean_value?(value)
    value == true || value == false
  end

  def generate_id
    Person.generate_id
  end

  def normalize_id(value)
    case value
    when Integer
      value
    when Float
      return generate_id if value.nan? || value.infinite?

      value.to_i
    when Numeric
      value.to_i
    when String
      stripped = value.strip
      stripped.match?(/\A[+-]?\d+\z/) ? stripped.to_i : generate_id
    else
      generate_id
    end
  end

  def normalize_age(value)
    case value
    when Integer
      value.negative? ? 0 : value
    when Float
      value.nan? || value.infinite? || value.negative? ? 0 : value.to_i
    when Numeric
      value.negative? ? 0 : value.to_i
    when String
      stripped = value.strip
      stripped.match?(/\A[+-]?\d+\z/) ? [stripped.to_i, 0].max : 0
    else
      0
    end
  end

  def normalize_permission(value)
    return value if value == true || value == false

    %w[y yes true 1].include?(value.to_s.strip.downcase)
  end
end

class Classroom
  attr_accessor :label
  attr_reader :students

  def initialize(label)
    @label = label
    @students = []
  end

  def students=(value)
    @students = value.is_a?(Array) ? value : []
  end

  def add_student(student)
    return nil unless student

    @students << student unless @students.include?(student)

    if student.respond_to?(:classroom=)
      student.classroom = self
    elsif student.respond_to?(:assign_classroom)
      student.assign_classroom(self)
    end

    student
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(*args, parent_permission: true, **kwargs)
    permission = parent_permission

    if args.empty? && (kwargs.key?(:age) || kwargs.key?(:name) || kwargs.key?(:classroom))
      age = kwargs.fetch(:age, 0)
      classroom = kwargs[:classroom]
      name = kwargs.fetch(:name, 'Unknown')
    else
      age, classroom, name, positional_permission = parse_student_args(args)
      permission = positional_permission unless positional_permission.nil?
    end

    super(name, age, parent_permission: permission)
    @classroom = nil
    self.classroom = classroom unless classroom.nil?
  end

  def classroom=(room)
    if @classroom && @classroom != room && @classroom.respond_to?(:students)
      @classroom.students.delete(self)
    end

    @classroom = room
    return if room.nil?
    return unless room.respond_to?(:students)

    unless room.students.is_a?(Array)
      return unless room.respond_to?(:students=)

      room.students = []
    end

    room.students << self unless room.students.include?(self)
  end

  def assign_classroom(room)
    self.classroom = room
  end

  def play_hooky
    '¯\\(ツ)/¯'
  end

  private

  def parse_student_args(args)
    age = args[0]
    classroom = nil
    name = 'Unknown'
    positional_permission = nil

    if args.length >= 2
      second = args[1]
      if second.nil? || second.is_a?(Classroom)
        classroom = second
      elsif boolean_value?(second)
        positional_permission = second
      else
        name = second
      end
    end

    if args.length >= 3
      third = args[2]
      if boolean_value?(third)
        positional_permission = third
      elsif !third.nil?
        name = third
      end
    end

    positional_permission = args[3] if args.length >= 4 && boolean_value?(args[3])

    [age, classroom, name, positional_permission]
  end
end

class Teacher < Person
  attr_reader :specialization

  def initialize(*args, parent_permission: true, **kwargs)
    if args.empty? && !kwargs.empty?
      age = kwargs.fetch(:age, 0)
      specialization = kwargs.fetch(:specialization, 'Unknown')
      name = kwargs.fetch(:name, 'Unknown')
    else
      age, specialization, name = parse_teacher_args(args)
    end

    age = kwargs[:age] if kwargs.key?(:age)
    specialization = kwargs[:specialization] if kwargs.key?(:specialization)
    name = kwargs[:name] if kwargs.key?(:name)

    super(name, age, parent_permission: true)
    self.specialization = specialization
  end

  def specialization=(value)
    text = value.to_s.strip
    @specialization = text.empty? ? 'Unknown' : text
  end

  def can_use_services?
    true
  end

  private

  def parse_teacher_args(args)
    age = 0
    specialization = 'Unknown'
    name = 'Unknown'

    case args.length
    when 0
      # Use defaults.
    when 1
      if numeric_like?(args[0])
        age = args[0]
      else
        name = args[0]
      end
    when 2
      if numeric_like?(args[0])
        age = args[0]
        specialization = args[1]
      else
        name = args[0]
        specialization = args[1]
      end
    else
      if numeric_like?(args[0])
        age = args[0]
        specialization = args[1]
        name = args[2]
      elsif numeric_like?(args[2])
        name = args[0]
        specialization = args[1]
        age = args[2]
      else
        age = args[0]
        specialization = args[1]
        name = args[2]
      end
    end

    [age, specialization, name]
  end

  def numeric_like?(value)
    return true if value.is_a?(Numeric)
    return false unless value.is_a?(String)

    value.strip.match?(/\A[+-]?\d+\z/)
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

  def rentals=(value)
    @rentals = value.is_a?(Array) ? value : []
  end

  def add_rental(*args)
    return nil unless args.length == 2

    first, second = args
    if first.respond_to?(:rentals) && !first.respond_to?(:title)
      person = first
      date = second
    else
      date = first
      person = second
    end

    Rental.new(date, self, person)
  end
end

class Rental
  attr_accessor :date, :book, :person

  def initialize(*args)
    raise ArgumentError, 'wrong number of arguments' unless args.length == 3

    @date, @book, @person = extract_parts(*args)

    if book_like?(@book)
      @book.rentals = [] if @book.respond_to?(:rentals=) && !@book.rentals.is_a?(Array)
      @book.rentals << self if @book.rentals.is_a?(Array) && !@book.rentals.include?(self)
    end

    if person_like?(@person)
      @person.rentals = [] if @person.respond_to?(:rentals=) && !@person.rentals.is_a?(Array)
      @person.rentals << self if @person.rentals.is_a?(Array) && !@person.rentals.include?(self)
    end
  end

  private

  def extract_parts(first, second, third)
    first_book = book_like?(first)
    second_book = book_like?(second)
    third_book = book_like?(third)
    first_person = person_like?(first)

    if first_book
      person_like?(second) ? [third, first, second] : [second, first, third]
    elsif second_book
      first_person ? [third, second, first] : [first, second, third]
    elsif third_book
      first_person ? [second, third, first] : [first, third, second]
    else
      [first, second, third]
    end
  end

  def book_like?(obj)
    obj.is_a?(Book) || (obj.respond_to?(:title) && obj.respond_to?(:rentals))
  end

  def person_like?(obj)
    obj.is_a?(Person) ||
      (obj.respond_to?(:name) && obj.respond_to?(:rentals) && !obj.respond_to?(:title))
  end
end

class App
  attr_reader :books, :people

  def initialize
    @books = []
    @people = []
  end

  def books=(value)
    @books = value.is_a?(Array) ? value : []
  end

  def people=(value)
    @people = value.is_a?(Array) ? value : []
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
    print 'Student(1 or 3) or Teacher(2)? '
    choice = read_line.downcase

    case choice
    when '1', '3', 's', 'student'
      create_student
    when '2', 't', 'teacher'
      create_teacher
    end
  end

  def create_student
    print 'Name: '
    name = read_line

    print 'Age: '
    age = parse_age(read_line)

    print 'Parent permission? '
    permission = parse_permission(read_line)

    student = Student.new(age, nil, name, parent_permission: permission)
    @people << student
    student
  end

  def create_teacher
    print 'Name: '
    name = read_line

    print 'Age: '
    age = parse_age(read_line)

    print 'Specialization: '
    specialization = read_line

    teacher = Teacher.new(age, specialization, name)
    @people << teacher
    teacher
  end

  def create_book
    print 'Title: '
    title = read_line

    print 'Author: '
    author = read_line

    book = Book.new(title, author)
    @books << book
    book
  end

  def create_rental
    puts 'Select a book'
    @books.each_with_index { |book, index| puts "#{index}: #{book.title}" }
    book_index = parse_index(read_line)

    puts 'Select person'
    @people.each_with_index { |person, index| puts "#{index}: #{person.name}" }
    person_index = parse_index(read_line)

    return nil unless valid_indices?(person_index, book_index)

    Rental.new(Date.today.to_s, @books[book_index], @people[person_index])
  end

  def list_rentals
    print 'ID of person: '
    person_id = parse_index(read_line)

    person = @people.detect { |pr| pr.id == person_id }
    return nil unless person

    person.rentals.each do |rental|
      puts "#{rental.date} - #{rental.book&.title}"
    end

    person.rentals
  end

  private

  def valid_indices?(person_index, book_index)
    person_index.is_a?(Integer) && book_index.is_a?(Integer) &&
      person_index >= 0 && person_index < @people.length &&
      book_index >= 0 && book_index < @books.length
  end

  def read_line
    line = gets
    line.nil? ? '' : line.to_s.chomp.strip
  end

  def parse_age(value)
    case value
    when Integer
      value.negative? ? 0 : value
    when Float
      value.nan? || value.infinite? || value.negative? ? 0 : value.to_i
    when Numeric
      value.negative? ? 0 : value.to_i
    when String
      stripped = value.strip
      stripped.match?(/\A[+-]?\d+\z/) ? [stripped.to_i, 0].max : 0
    else
      0
    end
  end

  def parse_permission(value)
    return value if value == true || value == false

    %w[y yes true 1].include?(value.to_s.strip.downcase)
  end

  def parse_index(value)
    stripped = value.to_s.strip
    stripped.match?(/\A\d+\z/) ? stripped.to_i : -1
  end
end
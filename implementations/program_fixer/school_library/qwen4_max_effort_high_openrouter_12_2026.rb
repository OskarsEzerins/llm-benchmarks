require 'date'

# ---------------------------------------------------------------------------
# Decorator pattern
# ---------------------------------------------------------------------------
class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} has not implemented method '#{__method__}'"
  end
end

class Decorator < Nameable
  attr_reader :nameable

  def initialize(nameable)
    super()
    @nameable = nameable
  end

  def correct_name
    @nameable.correct_name
  end
end

class TrimmerDecorator < Decorator
  def correct_name
    name = super.to_s
    name.length > 10 ? name[0, 10] : name
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    super.to_s.capitalize
  end
end

# ---------------------------------------------------------------------------
# Rental
# ---------------------------------------------------------------------------
class Rental
  attr_accessor :date, :book, :person

  def initialize(date, book, person)
    @date   = date
    @book   = book
    @person = person

    if @book.respond_to?(:rentals)
      @book.rentals ||= []
      @book.rentals << self unless @book.rentals.include?(self)
    end

    if @person.respond_to?(:rentals)
      @person.rentals ||= []
      @person.rentals << self unless @person.rentals.include?(self)
    end
  end
end

# ---------------------------------------------------------------------------
# Book
# ---------------------------------------------------------------------------
class Book
  attr_accessor :title, :author, :rentals

  def initialize(title, author)
    @title   = title
    @author  = author
    @rentals = []
  end

  def add_rental(person, date)
    Rental.new(date, self, person)
  end
end

# ---------------------------------------------------------------------------
# Classroom
# ---------------------------------------------------------------------------
class Classroom
  attr_accessor :label, :students

  def initialize(label)
    @label    = label
    @students = []
  end

  def add_student(student)
    return if student.nil?

    @students ||= []
    @students << student unless @students.include?(student)
    student.classroom = self if student.respond_to?(:classroom=)
    self
  end
end

# ---------------------------------------------------------------------------
# Person
# ---------------------------------------------------------------------------
class Person < Nameable
  attr_accessor :id, :name, :age, :rentals, :parent_permission

  @@next_id = 0

  def initialize(*args, parent_permission: true)
    name = 'Unknown'
    age  = 0

    args.flatten.each do |arg|
      case arg
      when Integer
        age = arg
      when String
        if arg.strip.match?(/\A-?\d+\z/)
          age = arg.to_i
        else
          name = arg
        end
      when nil
        next
      else
        name = arg.to_s
      end
    end

    @id   = (@@next_id += 1)
    @name = (name.nil? || name.to_s.strip.empty?) ? 'Unknown' : name
    @age  = age.to_i
    @age  = 0 if @age.negative?
    @parent_permission = normalize_permission(parent_permission)
    @rentals = []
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

  def normalize_permission(value)
    case value
    when true then true
    when false, nil then false
    when String then %w[y yes true].include?(value.strip.downcase)
    else
      value ? true : false
    end
  end
end

# ---------------------------------------------------------------------------
# Student
# ---------------------------------------------------------------------------
class Student < Person
  attr_reader :classroom

  def initialize(age = 0, classroom = nil, name = 'Unknown', parent_permission: true)
    if classroom.is_a?(String) && name == 'Unknown'
      name = classroom
      classroom = nil
    end

    super(name, age, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom unless classroom.nil?
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    return if room.nil?

    @classroom = room
    room.students ||= []
    room.students << self unless room.students.include?(self)
    room
  end

  alias_method :assign_classroom, :classroom=
end

# ---------------------------------------------------------------------------
# Teacher
# ---------------------------------------------------------------------------
class Teacher < Person
  attr_accessor :specialization

  def initialize(age = 0, specialization = nil, name = 'Unknown', parent_permission: true)
    if age.is_a?(String) && !age.strip.match?(/\A-?\d+\z/) &&
       (name.is_a?(Integer) || name.to_s.strip.match?(/\A-?\d+\z/))
      age, name = name, age
    end

    super(name, age, parent_permission: parent_permission)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end

# ---------------------------------------------------------------------------
# App
# ---------------------------------------------------------------------------
class App
  attr_accessor :books, :people, :rentals

  def initialize
    @books   = []
    @people  = []
    @rentals = []
  end

  def list_books
    if @books.nil? || @books.empty?
      puts 'No books available'
      return
    end

    @books.each do |bk|
      puts "title: #{bk.title}, author: #{bk.author}"
    end
  end

  def list_people
    if @people.nil? || @people.empty?
      puts 'No one has registered'
      return
    end

    @people.each do |human|
      puts "[#{human.class}] id: #{human.id}, Name: #{human.name}, Age: #{human.age}"
    end
  end

  def create_person
    print 'Do you want to create a student (1) or a teacher (2)? [Input the number]: '
    choice = read_input.to_s.strip.downcase

    case choice
    when '1', '3', 'student'
      create_student
    when '2', 'teacher'
      create_teacher
    else
      puts 'Invalid option'
      nil
    end
  end

  def create_student
    print 'Name: '
    nm = read_input
    print 'Age: '
    ag = parse_age(read_input)
    print 'Parent permission? [Y/N]: '
    perm = %w[y yes].include?(read_input.to_s.strip.downcase)

    stu = Student.new(ag, nil, nm, parent_permission: perm)
    @people << stu
    puts 'Student created successfully'
    stu
  end

  def create_teacher
    print 'Name: '
    nm = read_input
    print 'Age: '
    ag = parse_age(read_input)
    print 'Specialization: '
    spec = read_input
    spec = nil if spec.to_s.strip.empty?

    teacher = Teacher.new(ag, spec, nm)
    @people << teacher
    puts 'Teacher created successfully'
    teacher
  end

  def create_book
    print 'Title: '
    title = read_input
    print 'Author: '
    author = read_input

    book = Book.new(title, author)
    @books << book
    puts 'Book created successfully'
    book
  end

  def create_rental
    if @books.empty?
      puts 'No books available'
      return nil
    end

    if @people.empty?
      puts 'No people registered'
      return nil
    end

    puts 'Select a book'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    bi = parse_index(read_input)

    puts 'Select person'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    pi = parse_index(read_input)

    unless valid_indices?(pi, bi)
      puts 'Invalid selection'
      return nil
    end

    print 'Date: '
    date = read_input
    date = Date.today.to_s if date.to_s.strip.empty?

    rental = Rental.new(date, @books[bi], @people[pi])
    @rentals << rental
    puts 'Rental created successfully'
    rental
  end

  def list_rentals
    print 'ID of person: '
    pid = read_input.to_s.strip.to_i

    person = @people.find { |pr| pr.id == pid }

    if person.nil?
      puts "No person found with ID #{pid}"
      return
    end

    if person.rentals.nil? || person.rentals.empty?
      puts 'No rentals found'
      return
    end

    person.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  def run
    loop do
      show_menu
      choice = read_input
      break if choice.nil? || choice.to_s.strip.empty?

      case choice.to_s.strip
      when '1' then list_books
      when '2' then list_people
      when '3' then create_person
      when '4' then create_book
      when '5' then create_rental
      when '6' then list_rentals
      when '7'
        puts 'Thank you for using this app!'
        break
      else
        puts 'Invalid option'
      end
    end
  end

  private

  def show_menu
    puts ''
    puts 'Please choose an option by entering a number:'
    puts '1 - List all books'
    puts '2 - List all people'
    puts '3 - Create a person'
    puts '4 - Create a book'
    puts '5 - Create a rental'
    puts '6 - List all rentals for a given person id'
    puts '7 - Exit'
  end

  def read_input
    line = gets
    line.nil? ? nil : line.chomp
  end

  def parse_age(value)
    age = value.to_s.strip.to_i
    age.negative? ? 0 : age
  end

  def parse_index(value)
    str = value.to_s.strip
    return nil unless str.match?(/\A-?\d+\z/)

    str.to_i
  end

  def valid_indices?(p_i, b_i)
    return false if p_i.nil? || b_i.nil?

    p_i >= 0 && p_i < @people.length && b_i >= 0 && b_i < @books.length
  end
end
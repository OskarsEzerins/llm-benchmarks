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
      puts "[#{person.class}] id: #{person.id}, Name: #{person.name}, Age: #{person.age}"
    end
  end

  def create_person
    print 'Student (1) or Teacher (2)? '
    choice = gets&.chomp.to_s.strip
    case choice
    when '1'
      create_student
    when '2'
      create_teacher
    else
      puts 'Invalid selection. Please enter 1 or 2.'
    end
  end

  def create_student
    print 'Name: '
    name = gets&.chomp.to_s.strip
    if name.empty?
      puts 'Invalid name. Name cannot be empty.'
      return
    end

    print 'Age: '
    age_input = gets&.chomp.to_s.strip
    unless age_input.match?(/\A\d+\z/)
      puts 'Invalid age. Please enter a non-negative integer.'
      return
    end
    age = age_input.to_i

    print 'Parent permission? [Y/N]: '
    perm_input = gets&.chomp.to_s.strip.upcase
    unless %w[Y N].include?(perm_input)
      puts 'Invalid parent permission response. Please enter Y or N.'
      return
    end

    student = Student.new(age, nil, name, parent_permission: perm_input == 'Y')
    @people << student
  end

  def create_teacher
    print 'Name: '
    name = gets&.chomp.to_s.strip
    if name.empty?
      puts 'Invalid name. Name cannot be empty.'
      return
    end

    print 'Age: '
    age_input = gets&.chomp.to_s.strip
    unless age_input.match?(/\A\d+\z/)
      puts 'Invalid age. Please enter a non-negative integer.'
      return
    end
    age = age_input.to_i

    print 'Specialization: '
    spec = gets&.chomp.to_s.strip
    spec = 'General' if spec.empty?

    teacher = Teacher.new(age, spec, name)
    @people << teacher
  end

  def create_book
    print 'Title: '
    title = gets&.chomp.to_s.strip
    if title.empty?
      puts 'Invalid title. Title cannot be empty.'
      return
    end

    print 'Author: '
    author = gets&.chomp.to_s.strip
    if author.empty?
      puts 'Invalid author. Author cannot be empty.'
      return
    end

    @books << Book.new(title, author)
  end

  def create_rental
    if @books.empty? || @people.empty?
      puts 'Cannot create rental: books or people list is empty.'
      return
    end

    puts 'Select a book'
    @books.each_with_index { |book, index| puts "#{index}: #{book.title}" }
    book_input = gets&.chomp.to_s.strip

    puts 'Select person'
    @people.each_with_index { |person, index| puts "#{index}: #{person.name}" }
    person_input = gets&.chomp.to_s.strip

    unless book_input.match?(/\A\d+\z/) && person_input.match?(/\A\d+\z/)
      puts 'Invalid selection. Please enter valid integer indices.'
      return
    end

    book_index = book_input.to_i
    person_index = person_input.to_i

    unless valid_indices?(person_index, book_index)
      puts 'Invalid selection. Index out of bounds.'
      return
    end

    Rental.new(Date.today.to_s, @books[book_index], @people[person_index])
  end

  def list_rentals
    print 'ID of person: '
    pid_input = gets&.chomp.to_s.strip
    unless pid_input.match?(/\A\d+\z/)
      puts 'Invalid ID. Please enter a valid integer ID.'
      return
    end

    pid = pid_input.to_i
    person = @people.find { |pr| pr.id == pid }
    if person.nil?
      puts 'Person not found.'
      return
    end

    if person.rentals.empty?
      puts 'No rentals found for this person.'
      return
    end

    person.rentals.each { |rental| puts "#{rental.date} - #{rental.book.title}" }
  end

  private

  def valid_indices?(p_i, b_i)
    return false unless p_i.is_a?(Integer) && b_i.is_a?(Integer)

    p_i >= 0 && p_i < @people.length && b_i >= 0 && b_i < @books.size
  end
end

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} has not implemented method '#{__method__}'"
  end
end

class Decorator < Nameable
  attr_accessor :nameable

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
    name = super
    name.nil? ? '' : name[0, 10]
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    name = super
    name.nil? ? '' : name.capitalize
  end
end

class Rental
  attr_accessor :date, :book, :person

  def initialize(date, book, person)
    @date = date
    @book = book
    @person = person
    book.rentals << self if book && !book.rentals.include?(self)
    person.rentals << self if person && !person.rentals.include?(self)
  end
end

class Book
  attr_accessor :title, :author, :rentals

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
  attr_accessor :label, :students

  def initialize(label)
    @label = label
    @students = []
  end

  def add_student(student)
    @students << student unless @students.include?(student)
    student.classroom = self
  end
end

class Person < Nameable
  attr_accessor :id, :rentals
  attr_reader :name, :age, :parent_permission

  def initialize(age = 0, name = 'Unknown', parent_permission: true)
    super()
    @id = rand(1..1000)
    @name = normalize_name(name)
    @age = normalize_age(age)
    @parent_permission = normalize_permission(parent_permission)
    @rentals = []
  end

  def name=(value)
    @name = normalize_name(value)
  end

  def age=(value)
    @age = normalize_age(value)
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

  def normalize_age(value)
    if value.is_a?(Integer)
      value >= 0 ? value : 0
    elsif value.is_a?(String) && value.strip.match?(/\A\d+\z/)
      value.strip.to_i
    else
      0
    end
  end

  def normalize_name(value)
    return 'Unknown' if value.nil? || value.to_s.strip.empty?

    value.to_s
  end

  def normalize_permission(value)
    case value
    when true, false then value
    when String then %w[y yes true].include?(value.strip.downcase)
    else false
    end
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    self.classroom = classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom&.students&.delete(self) if @classroom && @classroom != room
    @classroom = room
    room.students << self if room && !room.students.include?(self)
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
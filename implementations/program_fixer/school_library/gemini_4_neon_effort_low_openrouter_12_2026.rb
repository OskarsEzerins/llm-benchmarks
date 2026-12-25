require 'date'

class App
  attr_accessor :books, :people, :rentals

  def initialize
    @books = []
    @people = []
    @rentals = []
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
    print 'Do you want to create a student (1) or a teacher (2)? [Input the number]: '
    choice = gets&.chomp

    case choice
    when '1'
      create_student
    when '2'
      create_teacher
    else
      puts 'Invalid option'
    end
  end

  def create_student
    print 'Name: '
    name = gets&.chomp
    name = 'Unknown' if name.nil? || name.strip.empty?

    print 'Age: '
    age_input = gets&.chomp
    unless valid_age?(age_input)
      puts 'Invalid age'
      return
    end

    print 'Has parent permission? [Y/N]: '
    perm_input = gets&.chomp&.upcase
    unless %w[Y N].include?(perm_input)
      puts 'Invalid parent permission response'
      return
    end

    student = Student.new(age_input.to_i, nil, name, parent_permission: perm_input == 'Y')
    @people << student
  end

  def create_teacher
    print 'Name: '
    name = gets&.chomp
    name = 'Unknown' if name.nil? || name.strip.empty?

    print 'Age: '
    age_input = gets&.chomp
    unless valid_age?(age_input)
      puts 'Invalid age'
      return
    end

    print 'Specialization: '
    specialization = gets&.chomp
    specialization = 'Unknown' if specialization.nil? || specialization.strip.empty?

    teacher = Teacher.new(age_input.to_i, specialization, name)
    @people << teacher
  end

  def create_book
    print 'Title: '
    title = gets&.chomp
    print 'Author: '
    author = gets&.chomp

    @books << Book.new(title.to_s, author.to_s)
  end

  def create_rental
    if @books.empty? || @people.empty?
      puts 'No books or people available'
      return
    end

    puts 'Select a book from the following list by number:'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    bi_input = gets&.chomp

    puts 'Select a person from the following list by number:'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    pi_input = gets&.chomp

    unless valid_integer?(bi_input) && valid_integer?(pi_input) && valid_indices?(pi_input.to_i, bi_input.to_i)
      puts 'Invalid selection'
      return
    end

    rental = Rental.new(Date.today.to_s, @books[bi_input.to_i], @people[pi_input.to_i])
    @rentals << rental
  end

  def list_rentals
    print 'ID of person: '
    pid = gets&.chomp.to_i
    person = @people.find { |pr| pr.id == pid }

    if person.nil?
      puts 'Person not found'
      return
    end

    if person.rentals.empty?
      puts 'No rentals found'
      return
    end

    person.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  private

  def valid_indices?(p_i, b_i)
    p_i >= 0 && p_i < @people.length && b_i >= 0 && b_i < @books.length
  end

  def valid_age?(input)
    valid_integer?(input) && input.to_i >= 0
  end

  def valid_integer?(input)
    !input.nil? && /\A\d+\z/.match?(input.strip)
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
    name = @nameable.correct_name.to_s
    name.length > 10 ? name[0, 10] : name
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    @nameable.correct_name.to_s.capitalize
  end
end

class Rental
  attr_accessor :date, :book, :person

  def initialize(date, book, person)
    @date = date
    @book = book
    @person = person
    @book.rentals << self unless @book.rentals.include?(self)
    @person.rentals << self unless @person.rentals.include?(self)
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
  attr_accessor :id, :name, :age, :rentals, :parent_permission

  def initialize(age, name = 'Unknown', parent_permission: true)
    super()
    @id = rand(1..1000)
    @name = name.nil? || name.to_s.strip.empty? ? 'Unknown' : name.to_s
    @age = [age.to_i, 0].max
    @parent_permission = !!parent_permission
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
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom if classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom = room
    room.students << self unless room.nil? || room.students.include?(self)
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
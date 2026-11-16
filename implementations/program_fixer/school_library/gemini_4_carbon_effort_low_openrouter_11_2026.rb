require 'date'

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
    name = super.to_s
    name.length > 10 ? name[0..9] : name
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    super.to_s.capitalize
  end
end

class Classroom
  attr_accessor :label
  attr_reader :students

  def initialize(label)
    @label = label
    @students = []
  end

  def add_student(student)
    @students << student unless @students.include?(student)
    student.classroom = self if student.classroom != self
  end
end

class Book
  attr_accessor :title, :author
  attr_reader :rentals

  def initialize(title, author)
    @title = title.to_s
    @author = author.to_s
    @rentals = []
  end

  def add_rental(person, date)
    Rental.new(date, self, person)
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

class Person < Nameable
  attr_reader :id, :parent_permission
  attr_accessor :name, :age, :rentals

  def initialize(age, name = 'Unknown', parent_permission: true)
    super()
    @id = rand(1..1000)
    @name = name.nil? || name.to_s.strip.empty? ? 'Unknown' : name.to_s
    @age = age.to_i
    @age = 0 if @age < 0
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
    self.classroom = classroom if classroom
  end

  def play_hooky
    '¯\(ツ)/¯'
  end

  def classroom=(room)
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
    @books.each do |bk|
      puts "Title: \"#{bk.title}\", Author: #{bk.author}"
    end
  end

  def list_people
    if @people.empty?
      puts 'No one has registered'
      return
    end
    @people.each do |human|
      puts "[#{human.class}] Name: #{human.name}, ID: #{human.id}, Age: #{human.age}"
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
      puts 'Invalid option. Please select 1 or 2.'
    end
  end

  def create_student
    print 'Age: '
    age_input = gets&.chomp
    unless valid_age?(age_input)
      puts 'Invalid age. Must be a non-negative integer.'
      return
    end
    age = age_input.to_i

    print 'Name: '
    name = gets&.chomp
    name = 'Unknown' if name.nil? || name.strip.empty?

    print 'Has parent permission? [Y/N]: '
    perm_input = gets&.chomp&.upcase
    unless %w[Y N].include?(perm_input)
      puts 'Invalid input for parent permission. Please enter Y or N.'
      return
    end
    permission = (perm_input == 'Y')

    student = Student.new(age, nil, name, parent_permission: permission)
    @people << student
    puts 'Person created successfully'
  end

  def create_teacher
    print 'Age: '
    age_input = gets&.chomp
    unless valid_age?(age_input)
      puts 'Invalid age. Must be a non-negative integer.'
      return
    end
    age = age_input.to_i

    print 'Name: '
    name = gets&.chomp
    name = 'Unknown' if name.nil? || name.strip.empty?

    print 'Specialization: '
    spec = gets&.chomp
    spec = 'Unknown' if spec.nil? || spec.strip.empty?

    teacher = Teacher.new(age, spec, name)
    @people << teacher
    puts 'Person created successfully'
  end

  def create_book
    print 'Title: '
    title = gets&.chomp
    title = 'Unknown' if title.nil? || title.strip.empty?

    print 'Author: '
    author = gets&.chomp
    author = 'Unknown' if author.nil? || author.strip.empty?

    book = Book.new(title, author)
    @books << book
    puts 'Book created successfully'
  end

  def create_rental
    if @books.empty? || @people.empty?
      puts 'Books or people list is empty. Cannot create rental.'
      return
    end

    puts 'Select a book from the following list by number'
    @books.each_with_index { |b, i| puts "#{i}) Title: \"#{b.title}\", Author: #{b.author}" }
    bi_input = gets&.chomp
    unless valid_integer?(bi_input)
      puts 'Invalid book selection.'
      return
    end
    bi = bi_input.to_i

    puts 'Select a person from the following list by number (not id)'
    @people.each_with_index { |p, i| puts "#{i}) [#{p.class}] Name: #{p.name}, ID: #{p.id}, Age: #{p.age}" }
    pi_input = gets&.chomp
    unless valid_integer?(pi_input)
      puts 'Invalid person selection.'
      return
    end
    pi = pi_input.to_i

    unless valid_indices?(pi, bi)
      puts 'Invalid selection indices.'
      return
    end

    print 'Date (YYYY-MM-DD): '
    date = gets&.chomp
    date = Date.today.to_s if date.nil? || date.strip.empty?

    rental = Rental.new(date, @books[bi], @people[pi])
    @rentals << rental
    puts 'Rental created successfully'
  end

  def list_rentals
    print 'ID of person: '
    pid_input = gets&.chomp
    unless valid_integer?(pid_input)
      puts 'Invalid ID format.'
      return
    end
    pid = pid_input.to_i

    p_obj = @people.detect { |pr| pr.id == pid }
    if p_obj.nil?
      puts 'Person not found.'
      return
    end

    puts 'Rentals:'
    if p_obj.rentals.empty?
      puts 'No rentals found for this person.'
    else
      p_obj.rentals.each { |r| puts "Date: #{r.date}, Book \"#{r.book.title}\" by #{r.book.author}" }
    end
  end

  private

  def valid_indices?(p_i, b_i)
    p_i >= 0 && p_i < @people.length && b_i >= 0 && b_i < @books.size
  end

  def valid_integer?(str)
    !str.nil? && str.match?(/\A\d+\z/)
  end

  def valid_age?(str)
    valid_integer?(str) && str.to_i >= 0
  end
end
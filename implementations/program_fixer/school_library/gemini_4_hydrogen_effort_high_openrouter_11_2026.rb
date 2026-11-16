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
    name.length > 10 ? name[0...10] : name
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    super.to_s.capitalize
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
    student.classroom = self unless student.classroom == self
  end
end

class Person < Nameable
  attr_accessor :id, :name, :age, :rentals, :parent_permission

  def initialize(age = 0, name = 'Unknown', parent_permission: true)
    super()
    @id = rand(1..1000)
    @name = name.nil? || name.to_s.strip.empty? ? 'Unknown' : name.to_s
    @age = normalize_age(age)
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

  def normalize_age(age)
    return age if age.is_a?(Integer) && age >= 0
    return age.to_i if age.is_a?(String) && age.strip.match?(/\A\d+\z/)

    0
  end

  def normalize_permission(permission)
    case permission
    when true, false
      permission
    when String
      %w[y yes true].include?(permission.strip.downcase)
    else
      !!permission
    end
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom = nil, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    self.classroom = classroom
  end

  def play_hooky
    '╰(°▽°)╯'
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
  attr_accessor :books, :people

  def initialize
    @books = []
    @people = []
  end

  def list_books
    if @books.empty?
      puts 'No books available'
      return
    end

    @books.each do |bk|
      puts "Title: #{bk.title}, Author: #{bk.author}"
    end
  end

  def list_people
    if @people.empty?
      puts 'No one has registered'
      return
    end

    @people.each do |human|
      puts "[#{human.class}] ID: #{human.id}, Name: #{human.name}, Age: #{human.age}"
    end
  end

  def create_person
    print 'Do you want to create a student (1) or a teacher (2)? [Input the number]: '
    choice = gets&.chomp&.strip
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
    name = gets&.chomp&.strip
    name = 'Unknown' if name.nil? || name.empty?

    print 'Age: '
    age_input = gets&.chomp&.strip
    if age_input.nil? || !age_input.match?(/\A\d+\z/)
      puts 'Invalid age'
      return
    end
    age = age_input.to_i

    print 'Has parent permission? [Y/N]: '
    perm_input = gets&.chomp&.strip&.upcase
    unless %w[Y N].include?(perm_input)
      puts 'Invalid parent permission response'
      return
    end

    student = Student.new(age, nil, name, parent_permission: perm_input == 'Y')
    @people << student
    puts 'Person created successfully'
  end

  def create_teacher
    print 'Name: '
    name = gets&.chomp&.strip
    name = 'Unknown' if name.nil? || name.empty?

    print 'Age: '
    age_input = gets&.chomp&.strip
    if age_input.nil? || !age_input.match?(/\A\d+\z/)
      puts 'Invalid age'
      return
    end
    age = age_input.to_i

    print 'Specialization: '
    specialization = gets&.chomp&.strip
    specialization = 'General' if specialization.nil? || specialization.empty?

    teacher = Teacher.new(age, specialization, name)
    @people << teacher
    puts 'Person created successfully'
  end

  def create_book
    print 'Title: '
    title = gets&.chomp&.strip
    title = 'Untitled' if title.nil? || title.empty?

    print 'Author: '
    author = gets&.chomp&.strip
    author = 'Unknown' if author.nil? || author.empty?

    @books << Book.new(title, author)
    puts 'Book created successfully'
  end

  def create_rental
    if @books.empty? || @people.empty?
      puts 'Books or people list is empty'
      return
    end

    puts 'Select a book from the following list by number'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    bi_input = gets&.chomp&.strip
    unless bi_input&.match?(/\A\d+\z/) && bi_input.to_i >= 0 && bi_input.to_i < @books.length
      puts 'Invalid book selection'
      return
    end
    bi = bi_input.to_i

    puts 'Select a person from the following list by number'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    pi_input = gets&.chomp&.strip
    unless pi_input&.match?(/\A\d+\z/) && valid_indices?(pi_input.to_i, bi)
      puts 'Invalid person selection'
      return
    end
    pi = pi_input.to_i

    Rental.new(Date.today.to_s, @books[bi], @people[pi])
    puts 'Rental created successfully'
  end

  def list_rentals
    print 'ID of person: '
    pid_input = gets&.chomp&.strip
    if pid_input.nil? || !pid_input.match?(/\A\d+\z/)
      puts 'Invalid ID'
      return
    end
    pid = pid_input.to_i

    p_obj = @people.detect { |pr| pr.id == pid }
    if p_obj.nil?
      puts 'Person not found'
      return
    end

    p_obj.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  private

  def valid_indices?(p_i, b_i)
    p_i.is_a?(Integer) && b_i.is_a?(Integer) &&
      p_i >= 0 && p_i < @people.length &&
      b_i >= 0 && b_i < @books.size
  end
end
require 'date'

class App
  attr_accessor :books, :people

  def initialize
    @books = []
    @people = []
  end

  def list_books
    if @books.nil? || @books.empty?
      puts 'No books available'
    else
      @books.each do |bk|
        puts "title: #{bk.title}, author: #{bk.author}"
      end
    end
  end

  def list_people
    if @people.nil? || @people.empty?
      puts 'No one has registered'
    else
      @people.each do |human|
        puts "[#{human.class}] id: #{human.id}, Name: #{human.name}, Age: #{human.age}"
      end
    end
  end

  def create_person
    print 'Student (1) or Teacher (2)? '
    choice = gets&.chomp&.strip
    if choice == '1'
      create_student
    elsif choice == '2'
      create_teacher
    else
      puts 'Invalid input. Please try again.'
    end
  end

  def create_student
    print 'Name: '
    nm = gets&.chomp
    print 'Age: '
    ag = gets&.chomp&.to_i || 0
    ag = 0 if ag.negative?
    print 'Parent permission? [Y/N] '
    perm_raw = gets&.chomp&.strip
    perm = %w[y yes true].include?(perm_raw&.downcase)
    nm = 'Unknown' if nm.nil?
    stu = Student.new(ag, nil, nm, parent_permission: perm)
    @people << stu
  end

  def create_teacher
    print 'Name: '
    nm = gets&.chomp
    nm = 'Unknown' if nm.nil?
    print 'Age: '
    ag = gets&.chomp&.to_i || 0
    ag = 0 if ag.negative?
    print 'Specialization: '
    spec = gets&.chomp || 'Unknown'
    t = Teacher.new(nm, spec, ag)
    @people.push(t)
  end

  def create_book
    print 'Title: '
    t = gets&.chomp || ''
    print 'Author: '
    a = gets&.chomp || ''
    @books << Book.new(t, a)
  end

  def create_rental
    puts 'Select a book from the following list by number'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    bi = gets&.to_i || 0
    puts 'Select a person from the following list by number'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    pi = gets&.to_i || 0
    unless valid_indices?(pi, bi)
      puts 'Invalid selection'
      return
    end
    Rental.new(Date.today, @books[bi], @people[pi])
  end

  def list_rentals
    print 'ID of person: '
    pid = gets&.chomp&.to_i || 0
    p_obj = @people.detect { |pr| pr.id == pid }
    if p_obj.nil?
      puts 'Person not found'
      return
    end
    p_obj.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  private

  def valid_indices?(p_i, b_i)
    p_i.is_a?(Integer) && b_i.is_a?(Integer) && p_i >= 0 && p_i < @people.length && b_i >= 0 && b_i < @books.size
  end
end

class Nameable
  def correct_name
    raise NotImplementedError, 'Nameable is an abstract class'
  end
end

class Decorator < Nameable
  attr_reader :nameable

  def initialize(nameable)
    @nameable = nameable
  end

  def correct_name
    @nameable.correct_name
  end
end

class TrimmerDecorator < Decorator
  def correct_name
    name = super
    name.to_s[0, 10]
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    name = super
    name.to_s.capitalize
  end
end

class Rental
  attr_accessor :date, :book, :person

  def initialize(date, book, person)
    @date = date
    @book = book
    @person = person
    book.rentals << self if book && book.rentals
    person.rentals << self if person && person.rentals
  end
end

class Book
  attr_accessor :title, :author, :rentals

  def initialize(title, author)
    @title = title || ''
    @author = author || ''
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
    return if student.nil?

    @students << student unless @students.include?(student)
    student.classroom = self if student.respond_to?(:classroom=)
  end
end

class Person < Nameable
  attr_accessor :id, :name, :age, :rentals, :parent_permission

  def initialize(name = 'Unknown', age = 0, parent_permission: true)
    @id = Random.rand(1..1000)
    @name = name.nil? ? 'Unknown' : name
    @age = age.to_i rescue 0
    @age = 0 if @age.negative?
    @parent_permission = if parent_permission.is_a?(String)
                           %w[y yes true 1].include?(parent_permission.strip.downcase)
                         else
                           !!parent_permission
                         end
    @rentals = []
  end

  def can_use_services?
    of_age? && @parent_permission
  end

  def correct_name
    @name.to_s
  end

  def add_rental(book, date)
    Rental.new(date, book, self)
  end

  private

  def of_age?
    @age.to_i >= 18
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom, name, parent_permission: true)
    super(name, age, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom if classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    return if room.nil?
    return unless room.respond_to?(:students)

    @classroom = room
    room.students ||= []
    room.students << self unless room.students.include?(self)
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(name, specialization, age = 0)
    super(name, age)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end
;; title: veterinary_clinic_pet_records
;; version: 1.0.0
;; summary: Smart contract for Veterinary Clinic Pet Records

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-UNAUTHORIZED (err u403))
(define-constant ERR-INVALID-INPUT (err u400))
(define-constant ERR-PET-EXISTS (err u409))
(define-constant ERR-APPOINTMENT-CONFLICT (err u410))

(define-data-var clinic-name (string-ascii 128) "Veterinary Clinic")
(define-data-var total-pets uint u0)
(define-data-var total-appointments uint u0)

(define-map pets
  { owner: principal, pet-id: uint }
  {
    name: (string-ascii 64),
    species: (string-ascii 32),
    breed: (string-ascii 64),
    age: uint,
    weight: uint,
    microchip-id: (string-ascii 32),
    registration-date: uint,
    last-checkup: uint
  }
)

(define-map pet-medical-records
  { owner: principal, pet-id: uint }
  {
    allergies: (string-ascii 256),
    medications: (string-ascii 512),
    vaccinations: (string-ascii 256),
    last-updated: uint
  }
)

(define-map appointments
  { appointment-id: uint }
  {
    owner: principal,
    pet-id: uint,
    appointment-type: (string-ascii 64),
    scheduled-date: uint,
    veterinarian: (string-ascii 64),
    status: (string-ascii 16),
    notes: (string-ascii 256)
  }
)

(define-map owner-pets
  { owner: principal }
  { pet-ids: (list 50 uint) }
)

(define-read-only (get-pet-record (owner principal) (pet-id uint))
  (map-get? pets { owner: owner, pet-id: pet-id })
)

(define-read-only (get-pet-medical-history (owner principal) (pet-id uint))
  (map-get? pet-medical-records { owner: owner, pet-id: pet-id })
)

(define-read-only (get-appointment (appointment-id uint))
  (map-get? appointments { appointment-id: appointment-id })
)

(define-read-only (get-owner-pets (owner principal))
  (map-get? owner-pets { owner: owner })
)

(define-public (register-pet
  (pet-id uint)
  (name (string-ascii 64))
  (species (string-ascii 32))
  (breed (string-ascii 64))
  (age uint)
  (weight uint)
  (microchip-id (string-ascii 32))
)
  (let
    (
      (owner tx-sender)
      (current-pet-count (var-get total-pets))
    )
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? pets { owner: owner, pet-id: pet-id })) ERR-PET-EXISTS)
    (map-set pets
      { owner: owner, pet-id: pet-id }
      {
        name: name,
        species: species,
        breed: breed,
        age: age,
        weight: weight,
        microchip-id: microchip-id,
        registration-date: burn-block-height,
        last-checkup: u0
      }
    )
    (var-set total-pets (+ current-pet-count u1))
    (ok true)
  )
)

(define-public (update-medical-records
  (pet-id uint)
  (allergies (string-ascii 256))
  (medications (string-ascii 512))
  (vaccinations (string-ascii 256))
)
  (let
    (
      (owner tx-sender)
    )
    (asserts! (is-some (map-get? pets { owner: owner, pet-id: pet-id })) ERR-NOT-FOUND)
    (map-set pet-medical-records
      { owner: owner, pet-id: pet-id }
      {
        allergies: allergies,
        medications: medications,
        vaccinations: vaccinations,
        last-updated: burn-block-height
      }
    )
    (ok true)
  )
)

(define-public (schedule-appointment
  (pet-id uint)
  (appointment-type (string-ascii 64))
  (scheduled-date uint)
  (veterinarian (string-ascii 64))
)
  (let
    (
      (owner tx-sender)
      (appointment-id (var-get total-appointments))
    )
    (asserts! (is-some (map-get? pets { owner: owner, pet-id: pet-id })) ERR-NOT-FOUND)
    (asserts! (> scheduled-date burn-block-height) ERR-INVALID-INPUT)
    (map-set appointments
      { appointment-id: appointment-id }
      {
        owner: owner,
        pet-id: pet-id,
        appointment-type: appointment-type,
        scheduled-date: scheduled-date,
        veterinarian: veterinarian,
        status: "scheduled",
        notes: ""
      }
    )
    (var-set total-appointments (+ appointment-id u1))
    (ok appointment-id)
  )
)

(define-public (update-appointment-status
  (appointment-id uint)
  (new-status (string-ascii 16))
)
  (let
    (
      (appointment (unwrap! (map-get? appointments { appointment-id: appointment-id }) ERR-NOT-FOUND))
    )
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-eq tx-sender (get owner appointment))) ERR-UNAUTHORIZED)
    (map-set appointments
      { appointment-id: appointment-id }
      (merge appointment { status: new-status })
    )
    (ok true)
  )
)

(define-public (record-checkup
  (pet-id uint)
  (notes (string-ascii 256))
)
  (let
    (
      (owner tx-sender)
      (pet (unwrap! (map-get? pets { owner: owner, pet-id: pet-id }) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (map-set pets
      { owner: owner, pet-id: pet-id }
      (merge pet { last-checkup: burn-block-height })
    )
    (ok true)
  )
)

(define-public (set-clinic-name (new-name (string-ascii 128)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set clinic-name new-name)
    (ok true)
  )
)

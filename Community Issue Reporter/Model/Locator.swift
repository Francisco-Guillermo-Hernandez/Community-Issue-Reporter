//
//  Locator.swift
//  Community Issue Reporter
//
//  Created by Francisco Hernandez on 20/3/26.
//

import Foundation

final class Locator: Identifiable, Codable {
    var id = UUID().uuidString
    var countryCode: String
    var firstLevel: String
    var secondLevel: String
    var thirdLevel: String
    var groupingId: String
    var cityId: String
    var groupingName: String
    var groupingNameCode: String
    var lat: Double
    var lng: Double
    var geoCode: String
    var zipCode: String
    var isCapitalCityRaw: Int
    var isDepartmentalCapitalRaw: Int
    var cityNameSortKey: String
    var legalGroupName: String
    var address: String
    var isCapitalCity: Bool { isCapitalCityRaw == 1 }
    var isDepartmentalCapital: Bool { isDepartmentalCapitalRaw == 1 }
    
    init(
        countryCode: String = "",
        firstLevel: String = "",
        secondLevel: String = "",
        thirdLevel: String = "",
        groupingId: String = "",
        cityId: String = "",
        groupingName: String = "",
        groupingNameCode: String = "",
        lat: Double = 0,
        lng: Double = 0,
        geoCode: String = "",
        zipCode: String = "",
        isCapitalCityRaw: Int = 0,
        isDepartmentalCapitalRaw: Int = 0,
        cityNameSortKey: String = "",
        legalGroupName: String = "",
        address: String = ""
    ) {
        self.countryCode = countryCode
        self.firstLevel = firstLevel
        self.secondLevel = secondLevel
        self.thirdLevel = thirdLevel
        self.groupingId = groupingId
        self.cityId = cityId
        self.groupingName = groupingName
        self.groupingNameCode = groupingNameCode
        self.lat = lat
        self.lng = lng
        self.geoCode = geoCode
        self.zipCode = zipCode
        self.isCapitalCityRaw = isCapitalCityRaw
        self.isDepartmentalCapitalRaw = isDepartmentalCapitalRaw
        self.cityNameSortKey = cityNameSortKey
        self.legalGroupName = legalGroupName
        self.address = address
    }
    
    func setCountryCode(_ countryCode: CountryCode)  {
        self.countryCode = countryCode.rawValue
    }

    /// The maps clear the city of the locator they are given while they move, so whoever
    /// needs to keep its own has to hand over a copy.
    func copy() -> Locator {
        Locator(
            countryCode: countryCode,
            firstLevel: firstLevel,
            secondLevel: secondLevel,
            thirdLevel: thirdLevel,
            groupingId: groupingId,
            cityId: cityId,
            groupingName: groupingName,
            groupingNameCode: groupingNameCode,
            lat: lat,
            lng: lng,
            geoCode: geoCode,
            zipCode: zipCode,
            isCapitalCityRaw: isCapitalCityRaw,
            isDepartmentalCapitalRaw: isDepartmentalCapitalRaw,
            cityNameSortKey: cityNameSortKey,
            legalGroupName: legalGroupName,
            address: address
        )
    }

}
